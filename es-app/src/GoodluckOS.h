#pragma once
#ifndef ES_APP_GOODLUCKOS_H
#define ES_APP_GOODLUCKOS_H

#include <string>

// What ES reads and changes of goodluckOS, read when a menu opens
namespace GoodluckOS
{
	// BAT: 61% | SND: 59% | BRT: 94% | USB: FILES, as ArkOS's ES shows the device
	std::string statusLine();

	// PRETTY_NAME of /etc/os-release
	std::string version();

	// The USB data port: false when this goodluckOS can't switch it
	bool canSwitchUsb();
	// "network", or the file mode's name: "files" in alvesmaicon's fork, "mtp" upstream
	std::string usbMode();
	std::string usbFilesMode();
	std::string usbAddress();
	bool hasInternet();
	// Takes a few seconds: the gadget restarts
	bool setUsbMode(const std::string& mode);

	// goodluckOS's overlay (its libEGL) draws its volume panel and status bar when ES shows a frame:
	// true while the panel may be up, after one of its files in /dev/shm changed
	bool overlayShowing();
	// Sleeps up to ms, less if the overlay's files change; true if they did
	bool waitOverlay(int ms);
}

#endif
