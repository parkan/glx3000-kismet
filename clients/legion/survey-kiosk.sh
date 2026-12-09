#!/usr/bin/env bash
# open the body-worn survey UI full-screen on the Legion Go (or any desktop).
#
# the rig's radios are monitor-only (no AP), so the handheld reaches it ONLY
# over wired USB-C ethernet into the LAN port -> a 192.168.1.x DHCP lease.
# the survey UI is plain HTTP on :80; LuCI's self-signed cert lives on :443, so
# we must pin http:// and stop the browser from auto-upgrading to https (which
# would land on the LuCI cert warning instead of the survey page).
set -u

URL="${SURVEY_URL:-http://192.168.1.1/survey/}"
RIG_HOST="${RIG_HOST:-192.168.1.1}"
WAIT_SECS="${SURVEY_WAIT:-20}"   # how long to wait for the wired lease before launching anyway

note() {
	# best-effort desktop toast; never fatal if no notifier is present
	command -v notify-send >/dev/null 2>&1 && notify-send -a Survey "Survey rig" "$1" || true
	echo "survey-kiosk: $1" >&2
}

# find a chromium-family browser: flatpak first (what Bazzite installs cleanly),
# then anything native. they all take the same --app/--kiosk flags.
detect_browser() {
	local id
	for id in org.chromium.Chromium com.google.Chrome \
	          io.github.ungoogled_software.ungoogled_chromium com.brave.Browser; do
		if flatpak info "$id" >/dev/null 2>&1; then
			echo "flatpak run $id"; return 0
		fi
	done
	local bin
	for bin in chromium chromium-browser google-chrome google-chrome-stable brave-browser; do
		if command -v "$bin" >/dev/null 2>&1; then
			echo "$bin"; return 0
		fi
	done
	return 1
}

BROWSER="$(detect_browser)" || {
	note "no chromium-family browser found -- run install.sh first"
	exit 1
}

# wait for the rig to answer over the wired link; the adapter can take a few
# seconds to enumerate and pull a lease. launch anyway at timeout so a transient
# blip doesn't leave a dead tile -- the browser will retry on reconnect.
deadline=$(( $(date +%s) + WAIT_SECS ))
until curl -sf -o /dev/null --max-time 2 "$URL"; do
	if [ "$(date +%s)" -ge "$deadline" ]; then
		note "rig not reachable at $RIG_HOST yet -- check the USB-C ethernet into the LAN port"
		break
	fi
	sleep 1
done

# --app: chromeless window (no tabs/omnibox). --start-fullscreen for the panel.
# --disable-features=HttpsUpgrades: the critical one -- otherwise chrome silently
# tries https://192.168.1.1 first, hits LuCI's cert on :443 (which answers, so it
# never falls back), and shows a cert warning instead of the survey UI.
# set KIOSK=1 for locked fullscreen (harder to exit) instead of plain fullscreen.
MODE="--app=$URL --start-fullscreen"
[ "${KIOSK:-0}" = "1" ] && MODE="--kiosk $URL"

# shellcheck disable=SC2086
exec $BROWSER \
	$MODE \
	--ozone-platform-hint=auto \
	--disable-features=HttpsUpgrades,HttpsFirstBalancedModeAutoEnable \
	--password-store=basic \
	--no-first-run \
	--no-default-browser-check \
	--disable-translate \
	--disable-session-crashed-bubble \
	--disable-pinch \
	--overscroll-history-navigation=0
