# OpenXWA for iPhone (unofficial fork)

This fork adds an **iPhone build** of [OpenXWA](https://github.com/elyosh/OpenXWA), elyosh's open-source reimplementation of *Star Wars: X-Wing Alliance*. It's a personal project, built for an iPhone Duo with a GameSir G8+ controller, and shared in case it's useful to someone else. Everything below the line is the original OpenXWA README.

> **About how this was made:** almost all of the iOS code and build work in this fork was done by [Claude Code](https://claude.com/claude-code), Anthropic's AI coding agent. The maintainer has no coding experience: he chose what to build, tested every build on his own phone and sent back the logs. Read the code with that in mind, and please report iPhone problems here, not to OpenXWA.

**You need your own copy of X-Wing Alliance (GOG or Steam). No game files are included.**

## Status

- The game runs natively on the iPhone (Metal through SDL3's GPU API), including the original missions and cutscenes.
- **XWA Upgrade 2025** works when imported with OpenXWA's Mod Importer on Windows and copied over (see below).
- **Controller first.** A full gamepad layout is built in (below). There are no touch flight controls; touch works as the pointer in the menus.
- **Testing has begun:** the menus, the controller layout and a few rounds in the flight simulator work on an iPhone with a DualShock 4-style pad. No full campaign playthrough has been attempted yet, so expect bugs.

## Install

You need iOS 17 or newer. The app isn't on the App Store, so you sideload it yourself.

- **LiveContainer (the way it's tested):** in LiveContainer, tap **+**, choose the URL option, and paste:

  ```
  https://github.com/m4bn9fftyy-hue/OpenXWA/releases/download/ios-latest/OpenXWA-iOS-unsigned.ipa
  ```

  To update, do the same and choose to replace the existing app.
- **SideStore, AltStore, Feather or Sideloadly:** download `OpenXWA-iOS-unsigned.ipa` from the [ios-latest release](https://github.com/m4bn9fftyy-hue/OpenXWA/releases/tag/ios-latest) and sign it with your tool.

## Copy your game files

- **The game:** copy everything inside your complete X-Wing Alliance install (the folder with `XWINGALLIANCE.EXE`) into a folder named **`xwa`** in the app's files, so it's `OpenXWA › xwa › XWINGALLIANCE.EXE` and so on.
- **Mods (optional):** import a mod such as XWA Upgrade 2025 with OpenXWA's **Mod Importer** on Windows (in OpenXWA Options › Mods). The importer isn't in the iPhone build. Then copy the imported mod's folder into **`OpenXWA › mods`**, and pick it in Options › Mods on the phone.

## Controls

**Menus:** left stick moves the pointer, **Cross** clicks, **Circle** goes back, **Options** = Esc. Touch works too. A **three-finger tap** shows or hides the keyboard, for typing a pilot name.

**Flight:** a tap (quick press) and a hold each have an action. **L2 held** gives a second layer, and **Triangle held** gives the wingman orders.

| Control | Tap | Hold |
| --- | --- | --- |
| Left stick | pitch / yaw | |
| Right stick ←→ / ↑↓ | roll / throttle up–down | |
| R2 | fire | |
| R1 | change weapon | firing mode |
| L1 | countermeasure | beam on/off |
| L2 | target in sights | second layer |
| Cross | nearest fighter | craft attacking me |
| Circle | next target | previous target |
| Square | attacker of my target | incoming warhead |
| Triangle | mission objective | wingman orders |
| D-pad ↑ / ↓ | laser / shield recharge | shields → lasers / lasers → shields |
| D-pad ← / → | shield settings / convergence | beam recharge / all lasers → shields |
| L3 / R3 | match speed / padlock | full throttle / cockpit–external view |
| Options / Share | game menu / on-screen buttons | — / reference sheet |

**On screen (flight):** a column of small buttons fades in when you touch the screen: **?** (the full reference sheet, with the L2 layer and wingman orders), **Approve/Hyperspace**, Gear, Dock, Pick up, Release, and Eject (tap twice). Holding **Share** also opens the reference sheet.

The layout draws on Saving Content's XWA quick reference guide, *Star Wars: Squadrons*' pad layout, and community XWA controller profiles.

## What this fork changes

- An iOS build script and GitHub Actions workflow ([`packaging/ios/`](packaging/ios/), [`.github/workflows/ios.yml`](.github/workflows/ios.yml)), so no Mac is needed.
- iOS-only code in `src/xwa_app/main.c` (controller scheme, keyboard, focus), and `src/xwa_app/ios_overlay.m` (on-screen buttons and reference sheet).
- A small patch to the Aeron engine (`packaging/ios/aeron-ios.patch`).

All credit for OpenXWA itself goes to [elyosh](https://github.com/elyosh/OpenXWA) and its contributors. Licensed under the GPL-3.0, like OpenXWA. Star Wars and X-Wing are trademarks of Lucasfilm Ltd.; this project isn't affiliated with or endorsed by Lucasfilm, Disney or the OpenXWA authors.

---

# OpenXWA

[![GitHub Release](https://img.shields.io/github/v/release/elyosh/OpenXWA)](https://github.com/elyosh/OpenXWA/releases/latest)
[![Visit our Discord server](https://img.shields.io/discord/1533001488391995442)](https://discord.gg/WBvYzczWfG)

![Screenshot of the Azzameen hangar in OpenXWA](assets/openxwa_hangar.jpg)

OpenXWA is an open-source reimplementation of the 1999 game *Star Wars:
X-Wing Alliance* for Windows, macOS, and Linux. It runs the original game data
natively on current systems while preserving the original experience and
offering optional modern enhancements.

> [!IMPORTANT]
> OpenXWA does not include any content from the original game. A complete
> installation of *X-Wing Alliance* is required.
>
> The game is available from
> [GOG](https://www.gog.com/en/game/star_wars_xwing_alliance) and
> [Steam](https://store.steampowered.com/app/361670/STAR_WARS__XWing_Alliance/).

## Graphics

OpenXWA offers classic and modern graphics modes. Classic mode preserves the
original game's appearance, while modern mode adds high-resolution rendering
and advanced lighting.

Modern graphics include:

- native widescreen rendering at the display resolution
- cascaded directional shadows, ambient occlusion, bloom, and motion blur
- anisotropic texture filtering
- 2x, 4x, or 8x MSAA
- AMD FidelityFX FSR 3.1.4 temporal anti-aliasing and upscaling
- HDR output

Original OPT models work in both modes. Modern mode can also load optional
replacement models, textures, interface art, and videos without modifying the
original game data.

## Smoother flight and modern controls

Single-player flight can run at a higher simulation rate for smoother motion
and more responsive input on modern displays. A classic timing mode remains
available when the original timing is preferred.

OpenXWA adds mouse flight control in both Virtual Stick and Direct modes, with
adjustable sensitivity and Y-axis inversion. Flight can be played with a mouse
and keyboard, so a joystick or gamepad is no longer required. Modern gamepads
and joysticks are also supported, with force-feedback effects translated to
gamepad rumble. Several controllers can be used at once, such as a HOTAS
stick, throttle and pedals. Keyboard keys and controller buttons can be
rebound.

## Getting started

1. Download the latest package for your platform from
   [GitHub Releases](https://github.com/elyosh/OpenXWA/releases/latest).
2. Extract or install the package and launch OpenXWA.
3. Select the folder containing a complete *X-Wing Alliance* installation when
   prompted.
4. To fly with a mouse, open **OpenXWA Options** in the options datapad and
   enable **Mouse Flight Control** in the **Mouse** tab.

To try features before they are released, download the
[development build](https://github.com/elyosh/OpenXWA/releases/tag/development)
instead. It's updated after every change and may have new bugs.

OpenXWA validates and remembers the selected installation. The folder must use
the installed game layout found in a GOG or Steam installation. For a raw CD
copy, first merge the contents of the `ALLIANCE` directory into the root.

Video, audio, controller, keyboard, mouse, VR and head tracking settings are in
**OpenXWA Options**, at the top of the options datapad.

Useful shortcuts:

| Key | Action |
|---|---|
| `Ctrl`+`F5` | Switch between modern and classic graphics |
| `Ctrl`+`F2` | Switch between split comparison and the selected view |
| `Ctrl`+`Alt`+`M` | Release or recapture the mouse during flight |

For unattended or development launches, pass the game-data folder on the
command line:

```sh
OpenXWA --game-data /path/to/xwa-data
```

Replacement assets, such as converted models, come from a mod. Choose one
under **Mods** in the options; the change takes effect the next time OpenXWA
starts. To use a mod folder for one launch only, pass it on the command line:

```sh
OpenXWA --mod /path/to/mod
```

Without a mod, the game uses the original assets. To make a mod, see
[Making mods for OpenXWA](modding/README.md).

## Supported platforms

| Platform | Target | Graphics backend |
|---|---|---|
| Windows | x86-64 | Direct3D 12 or Vulkan |
| macOS | macOS 13 or later; arm64 or x86-64 | Metal |
| Linux | x86-64; glibc 2.35 or later | Vulkan |

## Current state

Every original function not dedicated to multiplayer has been reimplemented,
including the digital iMUSE audio engine.

OpenXWA remains under active development. Bugs and differences from the
original game are still possible despite this level of coverage. Multiplayer
is not implemented.

## OpenTIE

Fans of Totally Games' space simulators may also be interested in
[OpenTIE](https://github.com/elyosh/OpenTIE), an open-source reimplementation
of *Star Wars: TIE Fighter* for Windows, macOS, and Linux.

## Community

Join the [TotallyOpen Discord server](https://discord.gg/WBvYzczWfG) to discuss
OpenXWA, OpenTIE, development, and the Totally Games flight simulators.

## System requirements

- a 64-bit system with a modern GPU
- a complete installation of *X-Wing Alliance*
- a mouse and keyboard, gamepad, or joystick for flight

Release packages include the required runtime libraries. Keep the executable,
libraries, resources, and shader directories together when moving an
installation.

## Building from source

The build requires CMake 3.20 or later, a C/C++ toolchain, SDL3, zstd,
FFmpeg, and SDL_shadercross. Release packaging pins its dependencies and
provides the reference for reproducible builds.

A local build must use the same SDL as the packages, not a system SDL. Build
it with `aeron/packaging/dependencies/build-sdl.sh <install prefix>` and pass
`-DCMAKE_PREFIX_PATH=<install prefix>` to CMake. CMake stops when it finds
another SDL. See
[aeron/packaging/dependencies/README.md](aeron/packaging/dependencies/README.md).

Platform-specific instructions are available for
[Windows](packaging/windows/README.md),
[macOS](packaging/macos/README.md), and
[Linux](packaging/linux/README.md).
