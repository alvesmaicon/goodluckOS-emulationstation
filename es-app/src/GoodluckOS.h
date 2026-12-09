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
}

#endif
