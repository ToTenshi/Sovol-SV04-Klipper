# Sovol-SV04-Klipper
This repository contains all the configuration files the Sovol SV04 needs to run Klipper,
including the IDEX modes Copy and Mirror, slicer profiles, macros, pictures and descriptions.

![KlipperSV04](docs/img/sv04klipper.png)

> **Fork of [Bully85/Sovol-SV04-Klipper](https://github.com/Bully85/Sovol-SV04-Klipper).** The original was last changed in November 2023.
> See [Differences from the original](#differences-from-the-original).

# _Für die deutsche Anleitung wählt bitte [READMEdeutsch.md](READMEdeutsch.md)_

Discord (community of the original project): https://discord.gg/22VQXyuq

# Differences from the original

Compared with the last state of the original (commit `b74f121`, 2023-11-23). All details are in the
[CHANGELOG](CHANGELOG.md).

**Installation**
- Original: pre-made Pi image (Google Drive) or KIAUH, config and firmware by hand.
- Here: a fresh, official MainsailOS and one script (`install/sv04-pi-setup.sh`). It backs up the old
  config, selects the chip (STM32/GD32) and the serial port, builds the matching firmware without
  `make menuconfig`, and later updates with `--update` without overwriting your offsets.
- A script installs the slicer profiles on Windows, macOS and Linux.

**Klipper and firmware**
- Original: firmware and image based on the Bully85 Klipper fork (v0.11) for the original display.
- Here: official Klipper (currently v0.14) is the default. Ready-made firmware for STM32 (`firmware.bin`)
  and GD32 (`firmware_GD32.bin`); `Firmware bin/build-firmware.sh` rebuilds them for any Klipper version.
  The original display with the fork is still possible (`firmware_display_fork.bin`).

**New macros and calibration**
- `SOVOL_MENU`: a menu with all calibration steps for Mainsail/Fluidd.
- Guided Z offset for both nozzles, change the Z offset during a print (`Z_OFFSET_MENU`),
  `PROBE_CHECK` (BLTouch accuracy), `BED_SCREWS_CHECK`, PID tuning, load/unload filament.
- Macros sorted into five tidy groups in Mainsail.
- Input shaping: preset without a sensor (allows 1500 instead of 1000 mm/s²), optionally measured per
  carriage with an ADXL345, without the `gcode_shell_command` extension.
- Leveling: more accurate BLTouch probing, bed mesh up to the bed edges with fade, more stable Z tilt.

**Bugs fixed from the original**
- Dual print: after a tool change the new nozzle printed up to 2 mm too high, because the macros waited
  for a Z move from the slicer. The T1 offset only took effect on the next Z move.
- Dual prints starting with T1 did not use the T1 offset. An X/Y offset of T1 was carried over into the
  next print.
- `PAUSE` and `CLEAN_NOZZLE` read a value that doesn't exist. Pausing in mirror mode could fail with
  "Move out of range".
- `[bed_screws]`: screws 2 and 4 were swapped. `min_extrude_temp` was 1 °C (now 170 °C).

**Slicers**
- New: Bambu Studio profiles, with upload to Mainsail and Mainsail in the *Device* tab.
- Copy/Mirror are limited to 150 mm width in all slicers, and the bed mesh covers both copies.
- PrusaSlicer: uploads to the printer instead of placeholders, unrelated Creality/Prusa presets removed.
  Cura: profiles in the user folder, so they survive Cura updates.

**Removed**
- The pre-made Pi image, the KIAUH guide, the `config/old config` folder and the donation request.

**New for developers**
- A [wiki](wiki/index.md) on structure and pitfalls, check scripts for the config
  (`tools/check_klipper_config.py`), a Z offset simulation and a live check of the printer
  (`tools/printer_check.py`).

# News

All changes are listed in the [CHANGELOG](CHANGELOG.md).

- **Cleaner multi-colour prints:** the parked nozzle cools to 180 °C and barely oozes
  (`SET_STANDBY_TEMP`). The Bambu presets use the prime tower, wipe on retract, lift only 0.2 mm and
  travel around walls. **Reinstall the Bambu presets.**
- **Pressure advance calibration:** `PA_CALIBRATE TOOL=0|1` prints a line test, then one button per
  line stores the value ([details](docs/Kalibrierung-Calibration.md#english)).
- **Mainsail inside Bambu Studio:** the Bambu profiles are pre-connected to `sv04.local`. The **Device**
  tab shows Mainsail, and *Print plate* uploads and starts the job. Other address: `--host` when installing.
- **Dual print fixed:** after a tool change the new nozzle now always returns to exactly the right
  height with its offset (before: up to 2 mm too high). A babystep on T1 only changes T1, on T0 both.
- **Upgrade guide:** [hardware upgrades towards Bambu Lab level](docs/Upgrades-Bambu-Standard.md), with
  what fits the SV04, what is shared with Bambu printers, effort and benefits.
- **Better leveling:** more accurate probing, bed mesh up to the bed edges, mesh fade, `BED_SCREWS_CHECK`,
  `PROBE_CHECK` (how repeatable is the BLTouch?).
  `--update` now also updates `printer.cfg` (port, chip and SAVE_CONFIG values are kept).
- **Change the Z offset during the print:** `Z_OFFSET_MENU` (dialog with ±0.01/±0.05 and Save),
  `Z_OFFSET_DOWN` / `Z_OFFSET_UP`.
- **Z offset fixed:** a measured value is used by the next print even before SAVE_CONFIG. The Mainsail
  Z offset panel (babystep + save) and `SAVE_Z_OFFSET` do the same thing. Z is re-homed after the Z tilt.
- **Renamed macros (important when updating):** `SOVOL_MENU` (was SV04_MENU), `CALIBRATE_Z_T1`,
  `SET_OFFSET_T1`. The old names couldn't be called by Klipper (digits in the middle of the name).

- **Installation only via a fresh MainsailOS.** The pre-made custom image is no longer supported.
  See [Installation](#installation). You don't need KIAUH: the new script `install/sv04-pi-setup.sh`
  sets up config, chip, serial port and firmware on the Pi.
- **Slicer installers for Windows, macOS and Linux:** `install/install-slicer-profiles-windows.cmd` or
  `install/install-slicer-profiles.sh` (Bambu Studio, Cura, PrusaSlicer).
- **New macros:** `SOVOL_MENU`, guided Z offset for both nozzles, `SAVE_Z_OFFSET`,
  `LOAD_FILAMENT` … ([Calibration & macros](docs/Kalibrierung-Calibration.md)).
  When updating, also copy `sv04_tools.cfg` and **keep your own `variables.cfg`**, because it holds your T1 offsets.
- **Input shaping without a sensor:** a preset is active by default and allows 1500 instead of 1000 mm/s².
  With an ADXL345, measure per carriage with `SHAPER_CALIBRATE_SV04` ([details](docs/Kalibrierung-Calibration.md#input-shaper)).
  When updating, also copy `input_shaper.cfg`. The `macro/shell_commands` folder is no longer needed.
- **New:** profiles for [Bambu Studio](<Bambu Studio Profile/README.md>).
- Start code for the slicers: [Cura](<Cura Profile/Startcode.md>), [PrusaSlicer](<Prusaslicer Profile/Startcode.md>)

# Introduction

The STM32 and GD32 versions of the printer need slightly different configs.
Both are included in `printer.cfg`, and you only need to uncomment the right block
(section *Z Stepper Settings*). You can check your chip by opening the electronics box, or by
running `Z_TILT_ADJUST`: with the wrong block, you get an error message.

# Features

- Copy mode (different temperatures possible, no separate first layer settings for the right extruder)
- Mirror mode (different temperatures possible, no separate first layer settings for the right extruder)
- Dual mode
- Single mode (left or right nozzle)
- Bed mesh only over the print area (also covers the second copy in Copy/Mirror)
- Input shaping: preset without a sensor (default) or measured per carriage with an ADXL345
- Guided Z offset calibration for both nozzles, filament load/unload, menu for Mainsail/Fluidd ([details](docs/Kalibrierung-Calibration.md))
- Original Sovol display (only with the [Bully85 Klipper fork](#optional-original-sovol-display))
- And much more

# Slicer profiles

Install all profiles at once (Bambu Studio, Cura 4/5, PrusaSlicer). Close the slicers first:

| System | How |
|--------|-----|
| Windows | Double-click `install/install-slicer-profiles-windows.cmd` |
| macOS / Linux | In a terminal in the repo folder: `./install/install-slicer-profiles.sh` |

The script finds the installed slicers (on Linux also Flatpak) and copies the printer, process and
filament profiles plus the 3D bed model. Bambu Studio and PrusaSlicer upload directly to the printer
(`sv04.local`, or another address with `--host 192.168.1.50` / Windows `-PrinterHost 192.168.1.50`).
Bambu Studio shows Mainsail in its **Device** tab. Details and manual installation:
[Bambu Studio](<Bambu Studio Profile/README.md>), [PrusaSlicer](<Prusaslicer Profile/README.md>),
[Cura](<Cura Profile/cura readme.md>).

In all profiles, COPY and MIRROR are limited to a 150 mm wide print area (left half of the bed).

# Requirements

- Raspberry Pi 3 or newer with Wi-Fi
    - Pi Zero won't work
    - Pi 2 may work, but is not recommended
- MicroSD card for the Raspberry Pi (at least 16 GB)
- SD card to flash the SV04 (max. 8 GB, FAT32 with 4096-byte clusters)
- [Raspberry Pi Imager](https://www.raspberrypi.com/software/)
- SSH access (Windows Terminal/PowerShell have it built in, alternatively [PuTTY](https://putty.org/))
- Optional: original 7" touch screen (KlipperScreen) and a camera

# Installation

Installation is done **only on a fresh MainsailOS**. You don't need KIAUH. MainsailOS (official,
via the Raspberry Pi Imager) already contains Klipper, Moonraker and Mainsail. Everything
SV04-specific is then done by **one script** on the Pi.

## 1. Install MainsailOS

1. Start the Raspberry Pi Imager and choose your Raspberry Pi model.
2. Operating system: *Other specific-purpose OS → 3D printing → Mainsail OS*.
3. In the settings (*Edit settings*), set the hostname (e.g. `sv04`), user name, password and
   Wi-Fi, and enable SSH in the *Services* tab.
4. Write the card, put it into the Pi and boot. After a few minutes Mainsail opens at
   `http://sv04.local` (or via the Pi's IP from your router).

## 2. Set up the SV04 with the script (recommended)

**First update MainsailOS:** In Mainsail under *Machine → Update Manager*, click *Update all*.
The image often ships an older Klipper, and the firmware must be built from the current version
(the script checks this).

Connect the printer to the Pi via USB and switch it on. Then connect [via SSH](#using-ssh) and run:

```sh
git clone https://github.com/ToTenshi/Sovol-SV04-Klipper.git ~/Sovol-SV04-Klipper
~/Sovol-SV04-Klipper/install/sv04-pi-setup.sh
```

The script asks a few questions (with the recommended answer as default) and then:

- backs up `~/printer_data/config` and copies the SV04 configuration (original Klipper, or the
  Bully85 fork for the original Sovol display),
- enables the matching Z stepper block for your chip (STM32 or GD32) and enters the serial port,
- builds the printer firmware with the right settings (no `make menuconfig`) and puts it into
  the Mainsail config folder as `firmware.bin`,
- optionally installs KlipperScreen with its official installer,
- arranges the macros in Mainsail as tidy groups (see below),
- restarts Klipper.

## 3. Flash the firmware

In Mainsail under *Machine*, download `firmware.bin` and copy it onto the SD card for the printer.
With the **original display unplugged**, insert the card and switch the printer on. Flashing takes
about 10 seconds. Then delete `firmware.bin` from the Mainsail config folder again.

## 4. Calibrate

Run `SOVOL_MENU` and work through the steps in order. See [Calibration & macros](docs/Kalibrierung-Calibration.md).

## Tidy macros in Mainsail

The script (or `python3 ~/Sovol-SV04-Klipper/install/mainsail_macro_groups.py` on the Pi) creates five
macro panels on the dashboard and switches Mainsail to expert mode. Then only these panels are shown,
not every internal macro:

| Panel | Macros | Visible |
|-------|--------|---------|
| 1 SV04 | `SOVOL_MENU`, `LOAD_FILAMENT`, `UNLOAD_FILAMENT` | standby, paused |
| 2 During print | `Z_OFFSET_MENU`, `Z_OFFSET_DOWN/UP` (babystep), `SAVE_Z_OFFSET`, `M600` (printing only) | always |
| 3 Calibration | Z tilt, bed screws, Z offset T0/T1, PID, input shaper | standby |
| 4 IDEX | `T0`, `T1`, Copy/Mirror mode, `CLEAN_NOZZLE` | standby |
| 5 Settings | `SET_OFFSET_T1`, `INPUT_SHAPER_SET`, `PREHEAT60/80` | standby |

Reload Mainsail afterwards (F5). Your own groups are kept. You can move, rename or change the panels
under *Settings → Macros*. `--remove` removes the SV04 groups again.

## Manual setup (without the script)

<details>
<summary>Build the firmware and upload the configuration by hand</summary>

### Build the firmware

Via SSH: `cd ~/klipper && make menuconfig` and choose:

| Option | Value |
|--------|-------|
| Micro-controller Architecture | STMicroelectronics STM32 |
| Processor model | STM32F103 |
| Bootloader offset | 28KiB bootloader |
| Clock Reference | 8 MHz crystal |
| Communication interface | Serial (on USART1 PA10/PA9) |
| Baud rate for serial port | 115200 |

These values also work for the GD32 version. Save with `Q` → `Y`, then
`make clean && make && cp out/klipper.bin ~/printer_data/config/firmware.bin`.

Without the Pi you can also build it on a Linux PC (with podman, docker or the ARM toolchain):
`"Firmware bin/build-firmware.sh" -p pi@<hostname>` reads the Klipper version from the Pi and builds
`firmware.bin` (STM32) and `firmware_GD32.bin` (GD32). Ready-made files for Klipper
v0.14.0-1-g7558e8c2f are in `Firmware bin/`.

### Upload the configuration

1. In Mainsail under *Machine*, upload all files from `config/Sv04-works-with origin-klipper`.
2. Check the serial port via SSH with `ls /dev/serial/by-id/` and enter it in `printer.cfg` under `[mcu] serial:`.
3. In `printer.cfg`, enable the matching *Z Stepper* block for your chip (STM32 or GD32).
4. Click *Save & Restart*.

</details>

## Optional: ADXL345 for input shaping

Without a sensor, a preset is active. To measure your printer, connect an ADXL345 to the Pi,
set up the Pi as a second MCU, and enable `[include adxl345.cfg]` in `printer.cfg`.
See [Calibration & macros](docs/Kalibrierung-Calibration.md#input-shaper).

## Optional: original Sovol display

The original Sovol display (DGUS/T5UID1) only works with the Klipper fork
[Bully85/klipper](https://github.com/Bully85/klipper). If you answer `display` in the script, it
switches Klipper to the fork, uses `config/SV04-with-display` and builds the firmware with display
support. Manually:

```sh
cd ~/klipper
git remote set-url origin https://github.com/Bully85/klipper
git fetch origin
git checkout -B master origin/master
sudo systemctl restart klipper
```

In `make menuconfig`, also enable *Enable extra low-level configuration options*, then
*Enable DGUS T5UID1 screen* → *USART3 (on PB11/PB10)*. Alternatively, flash the ready-made
`Firmware bin/firmware_display_fork.bin` (fork v0.11.0-261).

Fix the "invalid" message in Mainsail:

```sh
sudo nano ~/printer_data/systemd/moonraker.env
```
![moonraker.env1](docs/img/moonraker.env1.JPG)

Append `-g` to the end of the `MOONRAKER_ARGS` line:
![moonraker.env2](docs/img/moonraker.env2.JPG)

Save, reboot, then click *invalid* in Mainsail and run a *soft repair*.

## Optional: touch screen (KlipperScreen)

The script asks for it and uses the official installer. Manually:
`git clone https://github.com/KlipperScreen/KlipperScreen.git && ./KlipperScreen/scripts/KlipperScreen-install.sh`.
Then upload `KlipperScreen.conf` from the config folder.

# Updating

```sh
git -C ~/Sovol-SV04-Klipper pull
~/Sovol-SV04-Klipper/install/sv04-pi-setup.sh --update
```

If you installed from the former `sv04-bambu-calibration` branch, switch to `main` once before
pulling: `git -C ~/Sovol-SV04-Klipper fetch origin && git -C ~/Sovol-SV04-Klipper switch main`.

`--update` refreshes the macro files. If the firmware on the printer doesn't match Klipper on the Pi
(Klipper then warns "MCU 'mcu' has deprecated code … Recompiling and flashing is recommended"), it
offers to build the matching `firmware.bin`. Flash it as in step 3. For `printer.cfg` it shows the changes and asks first. Your
serial port, chip, includes and the `#*# SAVE_CONFIG` block (Z offset, PID) are kept. `variables.cfg`
is not touched, and a backup is made beforehand. What changed is listed in the
[CHANGELOG](CHANGELOG.md). If you update without the script, don't overwrite these two files.

# Using SSH

- Open Windows Terminal or PowerShell (on Linux/macOS: Terminal).
- Connect with `ssh username@hostname` (as set in the Raspberry Pi Imager) and enter your password.
- Exit with Ctrl+D.

# For developers and AI assistants

The [wiki](wiki/index.md) describes the structure, conventions, pitfalls and test methods of this repository.

**Checking the printer live:** `python3 tools/printer_check.py --host <printer IP> --key <Moonraker API key>`
reads the printer (does not move or change anything) and reports known problems, e.g. ignored
SAVE_CONFIG values, a missing Z offset, old firmware or outdated macros. The API key is shown in the
browser at `http://<printer IP>/access/api_key`. Store host and key locally in `tools/printer.local.env`
(`HOST=…`, `KEY=…`). That file is ignored by git, never commit the key.
