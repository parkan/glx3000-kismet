# glx3000-kismet

Custom OpenWrt 24.10.5 firmware for GL-iNet routers with
[Kismet](https://www.kismetwireless.net/) wireless survey tools.

Only Kismet is compiled from source. Everything else comes from
pre-built OpenWrt packages. The build uses the OpenWrt SDK for
cross-compilation and the Image Builder to assemble the final
firmware.

## This branch: GL-X3000 (Spitz AX)

This is the `gl-x3000-spitz` branch, which sets `device.mk` to the
MediaTek Filogic platform (`mediatek/filogic`, `aarch64_cortex-a53`,
`glinet_gl-x3000`). The X3000 is the originally intended survey
platform: mt76 radios (MT7981) plus a 5G modem whose multi-constellation GNSS
(external SMA antenna) would retire the USB-GPS setup entirely.

Status: scaffold. The survey app is device-agnostic and builds on
`main`, but this target has not been assembled or flashed with it yet.
Before any field use:

- Hard-disable the cellular modem (airplane mode / `AT+CFUN=4`) so the
  box never transmits -- the mission is passive-only. GNSS survives
  `CFUN=4`.
- Confirm mt76 monitor mode on both radios.

Flash (add `-F` if this target turns out to be DSA, like the MT1300 --
unverified for this board):

```
sysupgrade -n /tmp/*-sysupgrade.bin
```

## Device targets

The build is device-neutral on `main`. The only device-specific knob is
`device.mk`, which sets the OpenWrt target, package arch, device profile,
and any board-specific extra packages (`DEVICE_PACKAGES`) -- everything in
the Makefile derives from those. `main` ships `device.mk` unset, so `make
image` on the trunk stops with a "no device selected" error.

Build from a device branch, which overrides `device.mk` (and carries
only that board's hardware notes):

| branch            | board                     | target           |
|-------------------|---------------------------|------------------|
| `gl-mt1300-beryl` | GL-iNet GL-MT1300 Beryl   | ramips/mt7621    |
| `gl-x3000-spitz`  | GL-iNet GL-X3000 Spitz AX | mediatek/filogic |

To add a board, branch from `main`, set the target vars in `device.mk`,
and keep any device-specific README notes on that branch. Shared work
(the survey app/UI, clients, OUI db, build tooling) lands on `main` and
every device branch rebases on top of it.

## What's included

On top of the default OpenWrt image:

- kismet + kismet-capture-linux-wifi (2025-09-R1)
- gpsd, gpsd-clients, picocom
- luci + luci-ssl
- wget-ssl, curl, htop, nano, usbutils
- ext4 and vfat filesystem support, block-mount, e2fsprogs
- kmod-usb-acm (USB GPS dongles)
- the survey rig itself, baked in from the `files/` overlay: the `survey`
  and `radio` commands, the `/survey/` web UI, boot-time monitor
  interfaces, GPS clock sync, and Kismet's MAC-vendor (OUI) database

## Requirements

- podman (or docker with minor Makefile edits)
- make
- ~10 GB disk space (SDK + Image Builder + build artifacts)

## Building

```
make image
```

This handles everything: builds the container, downloads the SDK and
Image Builder, fetches feed dependencies, compiles Kismet, and
assembles the firmware image. Run it from a device branch -- the trunk
has no target selected.

The output lands at (paths derive from `device.mk`):

```
openwrt-imagebuilder-*/bin/targets/<target>/openwrt-24.10.5-<target>-<profile>-squashfs-sysupgrade.bin
```

### Other targets

```
make container   # build the podman container only
make kismet      # compile kismet packages only
make test        # run the host-side parser tests (no device needed)
make oui         # refresh the vendored OUI db from IEEE, then commit it
make clean       # remove build outputs (preserves SDK state)
make distclean   # remove everything, start from scratch
```

## Installing

### Option 1: sysupgrade (permanent)

This replaces the existing firmware. Settings are not preserved since
this is a different OpenWrt configuration.

**Via LuCI (web UI):**

1. Open `http://192.168.8.1` (default GL-iNet address)
2. Go to System -> Backup / Flash Firmware
3. Uncheck "Keep settings and retain the current configuration"
4. Upload the `*-sysupgrade.bin` file and confirm

**Via command line (from the router):**

```
scp openwrt-imagebuilder-*/bin/targets/*/*-sysupgrade.bin root@192.168.8.1:/tmp/
ssh root@192.168.8.1
sysupgrade -n /tmp/*-sysupgrade.bin
```

The `-n` flag discards existing settings, which is what you want for
a clean install of a different firmware build. Some targets (DSA-based
boards) also need `-F`; see the device branch's notes.

### Option 2: initramfs (temporary boot)

Boot the image from RAM without touching flash. Good for testing --
everything resets on reboot.

1. Connect to the router via ethernet
2. Power off the router
3. Hold the reset button, power on, and keep holding until the power
   LED flashes rapidly (bootloader recovery mode)
4. Set your IP to `192.168.1.2/24` (the bootloader listens on `192.168.1.1`)
5. Upload the initramfs image via TFTP or the bootloader's web recovery:

**Via web recovery:**

Open `http://192.168.1.1` in a browser and upload the
`*-initramfs-kernel.bin` file.

**Via TFTP:**

```
tftp 192.168.1.1
binary
put openwrt-imagebuilder-*/bin/targets/*/*-initramfs-kernel.bin
```

The router boots into the custom image. Nothing is written to flash.
Power cycle to return to the original firmware.

### After install

The router will be at `192.168.1.1` with OpenWrt defaults (no
password set). SSH in and set a root password:

```
ssh root@192.168.1.1
passwd
```

## The survey rig

The image boots as a passive, receive-only survey box. It never brings
up an access point, so reach it over **wired ethernet on a LAN port**.

What happens at boot, with no setup:

- `survey-monitor` creates one monitor interface per radio (`mon0`,
  `mon1`, ...). The radios are otherwise left disabled.
- gpsd starts on `/dev/ttyACM0` (a u-blox USB dongle such as the VK-172),
  bound to localhost. Plugging the dongle in later is fine.
- `gps-settime` restores the last saved clock, then sets it from GPS on
  the first fix. The box has no RTC and no NTP, so this is its only time
  source.
- A storage device labelled `kismet` (ext4) is mounted at `/mnt/kismet`.
  Prepare a card with `mkfs.ext4 -L kismet <device>`.

Kismet is not started at boot -- a survey session starts it.

### Web UI

Open `http://192.168.1.1/survey/` (plain HTTP). It starts and stops
sessions and shows a live device list with signal, channel, encryption
and vendor, plus GPS position and satellite count. Randomized client
probe MACs are hidden; access points are always shown.

Kismet's own UI is at `http://192.168.1.1:2501` while a session runs.
The login is fixed in `/etc/kismet/kismet_site.conf` as
`survey` / `survey` so the survey tools can reach it without the
first-run setup. Kismet listens on all interfaces; change the
credentials if the box is ever on a network you don't trust.

For a handheld kiosk launcher, see `clients/legion/`.

### Command line

```sh
survey start            # passive monitor capture on mon0/mon1 (default)
survey start scan       # active iw scan -- see below
survey status           # JSON: mode, uptime, device count, gps fix, log size
survey stop
```

A session is named `survey-YYYYmmdd-HHMMSS` and writes a kismetdb log
to `/mnt/kismet`. If no `kismet`-labelled storage is mounted, it logs to
RAM under `/tmp/survey/logs` and warns -- those logs are lost on reboot.

**Monitor mode** is the default and the only passive mode: full frame
capture on every radio, nothing transmitted. Each radio is pinned to the
channels its own phy reports, which matters on dual-band single-chip
radios where Kismet would otherwise give both the same hop list.

**Scan mode** runs `iw scan` in a loop and feeds the results to Kismet's
scan report API. It **transmits probe requests** and needs managed
interfaces, so it brings the radios up with `wifi up` if none exist. It
sees access points only, not clients. Use it only where transmitting is
acceptable. The interval comes from `scan_interval` in
`/etc/survey/config.json` and is read at session start.

```sh
radio off       # take the monitor interfaces down
radio on        # bring them back
radio status
```

### Running Kismet by hand

Nothing stops you using Kismet directly on the boot-time monitor
interfaces. Stop any survey session first, since both use port 2501:

```sh
kismet -c mon0 -c mon1
```

The site config already sends logs to `/mnt/kismet` and reads GPS from
the local gpsd, so no extra flags are needed for either.
