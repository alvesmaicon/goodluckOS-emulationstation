#include "GoodluckOS.h"

#include "LocaleES.h"
#include "VolumeControl.h"

#include <SDL_timer.h>

#include <fstream>
#include <sstream>
#include <cstdlib>
#include <cstring>
#include <arpa/inet.h>
#include <glob.h>
#include <ifaddrs.h>
#include <netinet/in.h>
#include <poll.h>
#include <sys/inotify.h>
#include <unistd.h>

namespace
{
	const char* USB_MODE = "/usr/local/bin/usb-mode.sh";

	std::string readWord(const std::string& path)
	{
		std::ifstream in(path);
		std::string word;
		in >> word;
		return word;
	}

	long readNumber(const std::string& path)
	{
		std::ifstream in(path);
		long value;
		return (in >> value) ? value : -1;
	}

	int battery()
	{
		glob_t g;
		long capacity = -1;
		if (glob("/sys/class/power_supply/*/type", 0, nullptr, &g) == 0)
		{
			for (size_t i = 0; i < g.gl_pathc && capacity < 0; i++)
			{
				std::string type = g.gl_pathv[i];
				if (readWord(type) == "Battery")
					capacity = readNumber(type.substr(0, type.size() - 4) + "capacity");
			}
		}
		globfree(&g);
		return (int)capacity;
	}

	int brightness()
	{
		glob_t g;
		long level = -1, max = -1;
		if (glob("/sys/class/backlight/*", 0, nullptr, &g) == 0 && g.gl_pathc > 0)
		{
			level = readNumber(std::string(g.gl_pathv[0]) + "/brightness");
			max = readNumber(std::string(g.gl_pathv[0]) + "/max_brightness");
		}
		globfree(&g);
		return level < 0 || max <= 0 ? -1 : (int)((level * 100 + max / 2) / max);
	}

	std::string percent(int value)
	{
		return value < 0 ? "--" : std::to_string(value) + "%";
	}
}

namespace GoodluckOS
{
	std::string statusLine()
	{
		std::string usb = "--";
		if (canSwitchUsb())
		{
			if (usbMode() != "network")
				usb = _("FILES");
			else
			{
				usb = usbAddress();
				if (usb.empty())
					usb = _("NETWORK");
			}
		}

		return "BAT: " + percent(battery()) +
			" | SND: " + percent(VolumeControl::getInstance()->getVolume()) +
			" | BRT: " + percent(brightness()) +
			" | USB: " + usb;
	}

	std::string version()
	{
		std::ifstream in("/etc/os-release");
		for (std::string line; std::getline(in, line); )
		{
			if (line.compare(0, 12, "PRETTY_NAME=") != 0)
				continue;

			std::string name = line.substr(12);
			if (name.size() >= 2 && name.front() == '"' && name.back() == '"')
				name = name.substr(1, name.size() - 2);

			return name;
		}
		return "goodluckOS";
	}

	bool canSwitchUsb()
	{
		return access(USB_MODE, X_OK) == 0;
	}

	std::string usbMode()
	{
		return readWord("/etc/player-flags/usb-mode") == "network" ? "network" : usbFilesMode();
	}

	std::string usbFilesMode()
	{
		std::ifstream in(USB_MODE);
		std::stringstream text;
		text << in.rdbuf();
		return text.str().find("mtp|network") != std::string::npos ? "mtp" : "files";
	}

	std::string usbAddress()
	{
		std::string address;
		struct ifaddrs* list = nullptr;
		if (getifaddrs(&list) != 0)
			return address;

		for (struct ifaddrs* a = list; a != nullptr; a = a->ifa_next)
		{
			if (a->ifa_addr == nullptr || a->ifa_addr->sa_family != AF_INET || std::string(a->ifa_name) != "usb0")
				continue;

			char text[INET_ADDRSTRLEN];
			if (inet_ntop(AF_INET, &((const struct sockaddr_in*)a->ifa_addr)->sin_addr, text, sizeof(text)))
				address = text;
		}
		freeifaddrs(list);
		return address;
	}

	bool hasInternet()
	{
		// The default route's destination is 00000000
		std::ifstream route("/proc/net/route");
		for (std::string line; std::getline(route, line); )
		{
			std::istringstream fields(line);
			std::string iface, destination;
			fields >> iface >> destination;
			if (destination == "00000000")
				return true;
		}
		return false;
	}

	bool setUsbMode(const std::string& mode)
	{
		if (mode != "network" && mode != usbFilesMode())
			return false;

		std::string command = std::string("doas -n ") + USB_MODE + " " + mode + " >/dev/null 2>&1";
		return system(command.c_str()) == 0;
	}

	// osd-notify.sh and hud-status.sh replace /dev/shm/hud-osd and hud-status; the panel stays 1.5 s (OSD_MS in
	// egl-overlay's hud.c), and a frame after it takes it off the screen
	static int overlayFd = -2;
	static Uint32 overlayUntil = 0;

	static bool readOverlay()
	{
		if (overlayFd == -2)
		{
			overlayFd = inotify_init1(IN_NONBLOCK | IN_CLOEXEC);
			if (overlayFd >= 0 && inotify_add_watch(overlayFd, "/dev/shm", IN_MOVED_TO | IN_CLOSE_WRITE) < 0)
			{
				close(overlayFd);
				overlayFd = -1;
			}
		}

		if (overlayFd < 0)
			return false;

		alignas(struct inotify_event) char buf[1024];
		bool changed = false;
		for (ssize_t n; (n = read(overlayFd, buf, sizeof(buf))) > 0; )
		{
			for (char* p = buf; p < buf + n; )
			{
				auto event = (struct inotify_event*)p;
				if (event->len > 0 && strncmp(event->name, "hud-", 4) == 0)
					changed = true;

				p += sizeof(struct inotify_event) + event->len;
			}
		}

		if (changed)
			overlayUntil = SDL_GetTicks() + 1700;

		return changed;
	}

	bool overlayShowing()
	{
		readOverlay();
		return !SDL_TICKS_PASSED(SDL_GetTicks(), overlayUntil);
	}

	bool waitOverlay(int ms)
	{
		if (readOverlay())
			return true;

		if (overlayFd < 0)
		{
			SDL_Delay(ms);
			return false;
		}

		struct pollfd fd = { overlayFd, POLLIN, 0 };
		return poll(&fd, 1, ms) > 0 && readOverlay();
	}
}
