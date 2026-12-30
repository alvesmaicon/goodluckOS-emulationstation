# EmulationStation for goodluckOS

[Batocera](https://batocera.org)'s EmulationStation, changed to run as a goodluckOS app: the themed game browser that players of other handheld systems know, on top of goodluckOS's own emulators. Nothing changes in the system, and goodluckOS's launcher stays as it is. It is not quite Batocera's program: [How it differs](#how-it-differs-from-batoceras) lists the changes.

Tested on a GA36-MB (Allwinner A33), with goodluckOS v0.1.0 and with a newer build.

It shows the systems of the launcher's tabs, with the same ROM folders and the same emulators: each start reads the launcher's catalog (`apps.puppy`) and makes one system for each ROM folder that exists, the second card's folders included. Names, descriptions and pictures come from the `gamelist.xml` in each ROM folder, the file that goodluckOS's [Scraper](https://github.com/alvesmaicon/goodluckOS-scraper) writes. A game without a picture there shows the launcher's icon for it, from the ROM folder's `icons`. The launcher's Games tab is the Ports system, with the same entries: the system's, those in HOME's `apps.puppy`, and the installed apps where the launcher lists them. Each keeps the launcher's name, and the rest comes from the Scraper's gamelist in `HOME/ports`.

## Installing

1. Download a zip from [Releases](../../releases) and copy it to the `apps` folder of the console's HOME, over USB or with the card in a card reader:
   - `EmulationStation-<version>.zip` (about 245 MB) for the first install. It carries two themes made for small screens, [nes-box](https://github.com/Jetup13/es-theme-nes-box) (the one it starts with, at 4:3) and [epic-cody](https://github.com/CodyV59/es-theme-epic-cody-RG351V).
   - `EmulationStation-<version>-update.zip` (about 22 MB) to update an installed one. It has no themes, and the ones installed stay.
2. On the console, install it in the App Installer (System -> App Installer). EmulationStation shows up in the Apps row.

To start the console straight into EmulationStation, press SELECT on it in the launcher (Autolaunch).

### Without the App Installer

goodluckOS's releases up to v0.1.0 don't have the App Installer yet. On those, install it by hand, with the card in a card reader or over USB:

1. Unzip `EmulationStation-<version>.zip` on the computer, and copy the `EmulationStation` folder into the `apps` folder of the console's HOME (make `apps` if there is none). `apps/EmulationStation/run.sh` should be there.
2. Open `apps.puppy`, in HOME, with a text editor, and add these lines at its end:

   ```
   [ENTRY]
   CATEGORY=Emulators/Frontends
   NAME=EmulationStation
   DESCRIPTION=A frontend for your games, with themes
   ICON=/home/player/apps/EmulationStation/icon.png
   COMMAND=cd /home/player/apps/EmulationStation && exec sh run.sh
   ```
3. Start the console, or restart it if it was on. EmulationStation shows up in the Emulators/Frontends tab, next to RetroArch.

To update it, unzip `EmulationStation-<version>-update.zip` and copy the files inside its `EmulationStation` folder into `apps/EmulationStation`, replacing the old ones. Copy the files, not the folder: a Mac's Finder replaces a whole folder, and the themes and settings in `data` would go with it.

Once goodluckOS has the App Installer, updates go through it, and the themes and settings in `data` stay. If EmulationStation then shows up twice in the launcher, take the lines out of `apps.puppy`.

## Using it

| | |
|---|---|
| START + SELECT | During a game, closes the game and goes back to EmulationStation. In EmulationStation, goes back to the launcher. |
| START | The main menu. |
| SELECT | The game list's options: sorting, filters, the theme's views. |
| Y | Search; held, a random game. |
| X (held) | Adds the game to Favorites, or takes it out. |
| Confirm (held) | The game's options: its media, collections, editing its details, scraping it. |

For names, descriptions, pictures and videos, use goodluckOS's [Scraper](https://github.com/alvesmaicon/goodluckOS-scraper) app (videos when its Videos option is on). Where the theme has a place for it, as nes-box and epic-cody have, a game's video plays a second after you stop on it, in a loop and without sound, in place of its picture. EmulationStation's own scraper only has IGDB (with a Twitch developer key of your own) and ArcadeDB (arcade games): ScreenScraper and TheGamesDB need developer keys that this build doesn't carry.

Icons you already set up for goodluckOS's launcher show up with nothing to turn on: `roms/snes/icons/super-mario.png` (or `.jpg`, `.jpeg`) is the picture of `roms/snes/super-mario.smc`. The picture in `gamelist.xml` comes first, then the ones in `roms/snes/images` if Search for Local Art is on, then the icon. EmulationStation only shows the icons, and never writes them into `gamelist.xml`.

The first start takes the launcher's language and confirm button (System Settings -> Input Settings -> Confirm button). After that they are EmulationStation's own settings: the language in System Settings, the buttons in System Settings -> Frontend Developer Options -> Switch confirm & cancel buttons.

The volume keys work as everywhere in goodluckOS, with its overlay's volume bar; EmulationStation's own volume popup and its right-stick volume are off (Sound Settings and Frontend Developer Options turn them on). On a goodluckOS without that overlay, such as v0.1.0, the first start turns the popup on. The main menu shows the battery, the volume, the brightness and the USB port's mode at the bottom. Where goodluckOS can switch the port, USB Port switches the cable between Files (HOME on the computer) and Network (the computer or a phone shares its internet with the console), as goodluckOS's System Settings does. With the internet on, Updates & Downloads -> Themes downloads more themes from Batocera's list. goodluckOS v0.1.0 has no USB network yet: there the menu has no USB Port, and the theme downloads have no internet to use. Quit closes EmulationStation, restarts or shuts down the console.

It brings menu music: eight tracks from Komiku's album "Hélice Awesome Dance Adventure !!", which Komiku gave to the public domain (CC0), in the app's `music` folder. Your own `.ogg` files go in `data/.emulationstation/music` and play instead of them; in a folder named after a system's theme folder (`snes`, `psx`...), a file plays only on that system once Sound Settings -> Only play system-specific music folder is on. Sound Settings turns the music off, and a theme that has music of its own, like epic-cody, plays that instead.

EmulationStation stays in memory while a game runs, and uses no CPU: about 37 MB on the A33. Games and ports opened from it run on Mesa's driver, even where goodluckOS's launcher would open them on ARM's Mali driver. With nothing moving on screen, it stops drawing and uses no CPU.

Its files stay in the app's folder, in `data/.emulationstation`: `es_settings.cfg` for the settings (delete it to start over from the launcher's), the themes, the collections and the log. `data/ports` has a small script for each port and their gamelist, written again from the launcher's Games tab at each start: favorites and play counts stay, but other changes to a port's details there don't.

## How it differs from Batocera's

Batocera's EmulationStation belongs to a whole system: its emulator launcher, its scripts, its folders. This one runs on goodluckOS instead, so parts of it changed. The changes are in this branch, behind the `GOODLUCKOS` build option, and in `goodluckos/app/` (see [Building](#building)); each commit says what it changes and why.

### Fitting goodluckOS

goodluckOS starts EmulationStation as an app. Each start writes its list of systems from the launcher's catalog, with the Games tab as Ports, so the systems, the ROM folders and the commands that open the games are the launcher's, and Batocera's emulator launcher is not needed. START + SELECT, which goodluckOS sends to the whole app, closes only the game, and EmulationStation waits until the game lets go of the screen and the sound before it draws again; in the menus it is a clean quit that saves the lists. During a game it hides its window, since the emulator needs the display. Restart and shut down go through goodluckOS's own commands, and Quit is back in the menu to go to the launcher. The translations come from the app's own files, since goodluckOS has no system locales, and a language change applies without a restart.

The first start takes the language and the confirm button from the launcher and writes a few settings for a 640x480 handheld: nes-box at 4:3, a fade between systems instead of a slide, the "enhanced" power saver, no clock and no network indicator (goodluckOS's status bar has both). The main menu ends with the battery, volume, brightness and USB mode, then goodluckOS's version. The brightness slider stops at the backlight's first level: with the GA36's ten levels, the lowest percents turned the screen off. Pictures that a theme draws wider than the screen, such as nes-box's art at 4:3, load at that size instead of the screen's, up to twice the screen, so they stay sharp. A system's music starts as soon as the carousel reaches it, without Batocera's one-second fade. Batocera plays videos through VLC, which goodluckOS doesn't have: here the app's own ffmpeg, built with only what the videos need, decodes a game's clip at the size the theme draws it, at the clip's own pace, and EmulationStation draws each frame. Its videos have no sound. goodluckOS's Videos (the launcher's video player) has a picture of the app's own in both themes, a cartoon TV, since nes-box only had a small film icon for it and epic-cody nothing: the themes stay as their authors made them, and EmulationStation looks in the app's `themes` folder for a system the theme in use lacks. Batocera's looks for pictures outside `gamelist.xml` only in `images`, and only with Search for Local Art on; this one also uses the launcher's `icons` folders, always. USB Port takes the place of Batocera's Network Settings: goodluckOS's consoles have no Wi-Fi, and since after v0.1.0 their USB cable is the network.

### The network

Batocera's EmulationStation asked a Zaparoo (NFC) service for its health at every start. That request is gone, and EmulationStation makes none on its own now: only the menus reach the network, for the theme list and its downloads, and for the scrapers. RetroAchievements and netplay are hidden, since goodluckOS's RetroArch never reads the logins EmulationStation keeps. Batocera's upgrade never shows: it downloads Batocera's upgrade script from GitHub and runs it. Theme downloads are faster too: with the TLS library in this build, Batocera's code read 16 kB every 20 ms, 0.8 MB/s.

Menus that run Batocera's own programs (Wi-Fi, Bluetooth, Kodi, overclocking, the store, the bezel project, time zones, backups) don't show either. That takes no change in the code: EmulationStation looks for each program before it shows its menu, and goodluckOS has none of them.

### The battery

Idle on the system view, Batocera's EmulationStation took 12 % of an A33 core, and 5 % with its "enhanced" power saver. This one takes none when nothing moves on screen. It checks for buttons every 15 ms, where SDL's wait is a 1 ms loop on these consoles. It opens the sound device only when a sound will play, so the codec and the headphone amplifier rest too, once the menu music is off: playing, the music takes a few percent of a core. A long game name or description scrolls through once and then rests at its start, and a scrolling description wakes EmulationStation only for its next pixel. goodluckOS's overlay (the volume and brightness bars, the status bar) draws inside EmulationStation's frames, so a sleeping EmulationStation wakes for a moment when the overlay changes. Where goodluckOS has that overlay, EmulationStation's own volume popup is off, and a volume key shows one bar, the same as in games.

### Left out

Some menus need Batocera's launcher or its folders, so they are hidden: save states (Batocera's are in its own folders and load through its own launcher), Batocera's emulator options (per game and per system), Zaparoo, RomM, the keyboard layout, and the search for games with netplay or achievements. The build leaves out FreeImage and VLC, which goodluckOS doesn't have: pictures load through stb_image, and videos play through the app's own ffmpeg.

## Building

On a PC with Docker (Intel or Apple Silicon; on a Mac, Colima or Docker Desktop), from this repository's `goodluckos` branch:

```
goodluckos/build.sh                  # the app for the console, in goodluckos/out/EmulationStation
goodluckos/build.sh app              # the App Installer's zips: the full one and the update
goodluckos/build.sh native           # EmulationStation for this machine, in goodluckos/out/native
goodluckos/build.sh shot list "Escape _ |"   # the native one in Xvfb on a made-up console, a screenshot at each "|"
goodluckos/build.sh closure          # the libraries the console's binary needs that goodluckOS lacks (none)
goodluckos/build.sh term             # START + SELECT as goodluckOS sends it, during a game and in the menu
```

The build runs in the `goodluckos-es` image, on a copy of the source in the `es-work` volume, where the downloads and build trees stay too. `APP_VERSION` names the zips (default: `git describe`). The `shot` keys are xdotool's: in Batocera's naming Escape is confirm and Return is back; F1 is START, F2 SELECT.

The changes to EmulationStation's code are in this branch, behind three CMake options: `ENABLE_FREEIMAGE=OFF` (pictures through stb_image), `ENABLE_VLC=OFF` (no VLC: the videos go through ffmpeg) and `GOODLUCKOS=ON` (the rest, searchable as `GOODLUCKOS`). The binary needs only SDL2, SDL2_mixer, FreeType, ALSA, udev and GLES 2, all in goodluckOS; it carries its own curl, with Mbed TLS linked in, since goodluckOS has no curl, and its own ffmpeg for the videos (FFmpeg with only the MP4, MKV/WebM and AVI formats and the H.264, MPEG-4, VP8 and VP9 codecs), since goodluckOS v0.1.0 has none.

| | |
|---|---|
| `goodluckos/app/` | what goes in the zip besides the binary: `run.sh` (systems and first settings, then EmulationStation), `gen-systems.awk` (the launcher's catalog as `es_systems.cfg`), `gen-ports.awk` and `gen-ports-gamelist.awk` (the Games tab as the Ports system), `es_input.cfg` (the console's pad), `themes/` (the Videos system for nes-box and epic-cody), `app.puppy`, the icon |
| `goodluckos/tools/videos-art.py` | draws the Videos system's picture (Python with Pillow) |
| `goodluckos/test/console/` | the made-up console for `shot` and `term`: the launcher's catalog and settings, a few games, their pictures in `gamelist.xml` and in `icons`, a scraped port, stand-ins for the system's commands |
| `goodluckos/build.sh`, `Dockerfile`, `armhf.cmake` | the build |

## Licenses

EmulationStation is MIT ([LICENSE.md](../LICENSE.md)). The zip's `licenses/` folder has those of its fonts (Open Sans, Ubuntu), [curl](https://curl.se/docs/copyright.html), [Mbed TLS](https://github.com/Mbed-TLS/mbedtls) (Apache-2.0) and [FFmpeg](https://ffmpeg.org/legal.html) (LGPL-2.1, built unchanged from its release; `licenses/ffmpeg.txt` names the release and the build options). The menu music is CC0 (`licenses/music.txt`). The Videos picture is this repository's own, drawn by `goodluckos/tools/videos-art.py`, under its MIT license. The themes go unchanged, each with its author's terms: epic-cody is CC BY-NC-SA 4.0, and nes-box's readme allows copies but not modified versions or selling it.
