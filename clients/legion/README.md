# Legion Go survey client

Full-screen launcher for the body-worn survey UI, for a Bazzite handheld (the
Legion Go 2 is the wide-landscape client; see the `>=860px` rail layout in
`files/www/survey/app.css`). Lives *near* the build, not in the firmware image --
it installs entirely in user scope, nothing is baked into the rig.

## how the handheld reaches the rig

The rig's radios are monitor-only (no AP), so the client connects **over wired
USB-C ethernet into the router's LAN port** -> a `192.168.1.x` DHCP lease ->
`http://192.168.1.1/survey/`. The survey UI is plain HTTP on `:80`; LuCI's
self-signed cert is on `:443`. The launcher pins `http://` and disables Chrome's
silent HTTPS upgrade, otherwise the browser tries `:443`, LuCI answers, and you
get a cert warning instead of the survey page.

## install

Copy this directory to the handheld and run:

```sh
./install.sh
```

It will, in user scope (no root, no rpm-ostree):

- install the `org.chromium.Chromium` flatpak **only if** no chromium-family
  browser (native or flatpak) is already present;
- drop the launcher at `~/.local/bin/survey-kiosk`;
- register a desktop entry **"Survey (Rig)"** with an icon.

## launch

- **Desktop mode:** open **Survey (Rig)** from the app menu (or run
  `~/.local/bin/survey-kiosk`).
- **Game Mode:** Steam -> *Add a Non-Steam Game* -> *Browse* to
  `~/.local/bin/survey-kiosk` (set the filter to *All Files*). It renders in the
  gamescope session like any game.

## config (env vars)

| var            | default                        | meaning                                  |
|----------------|--------------------------------|------------------------------------------|
| `SURVEY_URL`   | `http://192.168.1.1/survey/`   | page to open                             |
| `RIG_HOST`     | `192.168.1.1`                  | host named in the "not reachable" toast  |
| `SURVEY_WAIT`  | `20`                           | seconds to wait for the wired lease      |
| `KIOSK`        | `0`                            | `1` = locked `--kiosk` fullscreen        |

Default is `--app` + `--start-fullscreen` (chromeless, but easy to exit with
Alt+F4 / Super). Set `KIOSK=1` for a locked tile you can't fat-finger out of.

## troubleshooting

- **cert warning / LuCI login instead of the survey UI** -- something upgraded to
  https. Confirm you launched via `survey-kiosk` (not by typing the URL), and that
  the browser is chromium-family; the `--disable-features=HttpsUpgrades` flag is
  what prevents it.
- **"rig not reachable"** -- the USB-C ethernet adapter hasn't pulled a lease.
  Check it's in the **LAN** port (not WAN), `ping 192.168.1.1`, then relaunch.
- **text too small/large** -- the window follows the desktop scale. Ctrl+`+` /
  Ctrl+`-` zooms; or export `--force-device-scale-factor=1.25` territory by
  editing the launcher if you want it pinned.
- **touch targets** -- the UI is already sized for a finger (44px controls); if
  something feels cramped, it's the page zoom, not the layout.
