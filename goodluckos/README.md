# EmulationStation for goodluckOS

[Batocera](https://batocera.org)'s EmulationStation as an app for goodluckOS's App Installer: the themed game browser that players of other handheld systems know, on top of goodluckOS's own emulators. Nothing changes in the system, and goodluckOS's launcher stays as it is.

It shows the systems of the launcher's tabs, with the same ROM folders and the same emulators: each start reads the launcher's catalog (`apps.puppy`) and makes one system for each ROM folder that exists, the second card's folders included. Names, descriptions and pictures come from the `gamelist.xml` in each ROM folder, the file that goodluckOS's [Scraper](https://github.com/alvesmaicon/goodluckOS-scraper) writes.

## Installing

1. Download a zip from [Releases](../../releases) and copy it to the `apps` folder of the console's HOME, over USB or with the card in a card reader:
   - `EmulationStation-<version>.zip` (about 235 MB) for the first install. It carries two themes made for small screens, [nes-box](https://github.com/Jetup13/es-theme-nes-box) (the one it starts with, at 4:3) and [epic-cody](https://github.com/CodyV59/es-theme-epic-cody-RG351V).
   - `EmulationStation-<version>-update.zip` (about 11 MB) to update an installed one. It has no themes, and the ones installed stay.
2. On the console, install it in the App Installer (System -> App Installer). EmulationStation shows up in the Apps row.

To start the console straight into EmulationStation, press SELECT on it in the launcher (Autolaunch).

## Using it

| | |
|---|---|
| START + SELECT | During a game, closes the game and goes back to EmulationStation. In EmulationStation, goes back to the launcher. |
| START | The main menu. |
| SELECT | The game list's options: sorting, filters, the theme's views. |
| Y | Search; held, a random game. |
| X (held) | Adds the game to Favorites, or takes it out. |
| Confirm (held) | The game's options: its media, collections, editing its details, scraping it. |

For names, descriptions and pictures, use goodluckOS's [Scraper](https://github.com/alvesmaicon/goodluckOS-scraper) app. EmulationStation's own scraper only has IGDB (with a Twitch developer key of your own) and ArcadeDB (arcade games): ScreenScraper and TheGamesDB need developer keys that this build doesn't carry.

The first start takes the launcher's language and confirm button (System Settings -> Input Settings -> Confirm button). After that they are EmulationStation's own settings: the language in System Settings, the buttons in System Settings -> Frontend Developer Options -> Switch confirm & cancel buttons.

The volume keys work as everywhere in goodluckOS, with its overlay's volume bar; EmulationStation's own volume popup and its right-stick volume are off (Sound Settings and Frontend Developer Options turn them on). The main menu shows the battery, the volume, the brightness and the USB port's mode at the bottom. USB Port switches the cable between Files (HOME on the computer) and Network (the computer or a phone shares its internet with the console), as goodluckOS's System Settings does. With the internet on, Updates & Downloads -> Themes downloads more themes from Batocera's list. Quit closes EmulationStation, restarts or shuts down the console.

EmulationStation stays in memory while a game runs: about 37 MB on the A33, and no CPU. Games opened from it run on Mesa's driver, even those the launcher opens on ARM's Mali driver. With nothing moving on screen, it stops drawing and uses no CPU.

Its files stay in the app's folder, in `data/.emulationstation`: `es_settings.cfg` for the settings (delete it to start over from the launcher's), the themes, the collections and the log.

### What goodluckOS's EmulationStation leaves out

Batocera's EmulationStation belongs to a whole system, and some of its menus run that system's programs or need its folders. These are hidden: RetroAchievements, netplay, Batocera's upgrade, save states (Batocera's are in its own folders and load through its own launcher), per-system emulator settings, Zaparoo, RomM, the keyboard layout and video previews (it plays no video: where a theme has one, it shows the game's picture).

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

The changes to EmulationStation's code are in this branch, behind three CMake options: `ENABLE_FREEIMAGE=OFF` (pictures through stb_image), `ENABLE_VLC=OFF` (no video) and `GOODLUCKOS=ON` (the rest, searchable as `GOODLUCKOS`). The binary needs only SDL2, SDL2_mixer, FreeType, ALSA, udev and GLES 2, all in goodluckOS; it carries its own curl, with Mbed TLS linked in, since goodluckOS has no curl.

| | |
|---|---|
| `goodluckos/app/` | what goes in the zip besides the binary: `run.sh` (systems and first settings, then EmulationStation), `gen-systems.awk` (the launcher's catalog as `es_systems.cfg`), `es_input.cfg` (the console's pad), `app.puppy`, the icon |
| `goodluckos/test/console/` | the made-up console for `shot` and `term`: the launcher's catalog and settings, a few games, stand-ins for the system's commands |
| `goodluckos/build.sh`, `Dockerfile`, `armhf.cmake` | the build |

## Licenses

EmulationStation is MIT ([LICENSE.md](../LICENSE.md)). The zip's `licenses/` folder has those of its fonts (Open Sans, Ubuntu), [curl](https://curl.se/docs/copyright.html) and [Mbed TLS](https://github.com/Mbed-TLS/mbedtls) (Apache-2.0). The themes go unchanged, each with its author's terms: epic-cody is CC BY-NC-SA 4.0, and nes-box's readme allows copies but not modified versions or selling it.
