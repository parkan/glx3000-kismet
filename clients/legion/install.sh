#!/usr/bin/env bash
# install the survey kiosk launcher on a Bazzite handheld (Legion Go et al).
#
# bazzite is immutable, so everything here is user-scope: a flatpak --user
# browser, a launcher in ~/.local/bin, a .desktop in ~/.local/share/applications
# and an icon. no root, no rpm-ostree, nothing baked into the rig firmware.
# idempotent -- safe to re-run.
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
ICONS="$HOME/.local/share/icons/hicolor/scalable/apps"
BROWSER_ID="org.chromium.Chromium"

mkdir -p "$BIN" "$APPS" "$ICONS"

# a chromium-family browser is required for clean --app/--kiosk mode. install the
# flatpak only if nothing suitable is already present (native or flatpak).
have_browser() {
	local id bin
	for id in org.chromium.Chromium com.google.Chrome \
	          io.github.ungoogled_software.ungoogled_chromium com.brave.Browser; do
		flatpak info "$id" >/dev/null 2>&1 && return 0
	done
	for bin in chromium chromium-browser google-chrome google-chrome-stable brave-browser; do
		command -v "$bin" >/dev/null 2>&1 && return 0
	done
	return 1
}

if have_browser; then
	echo "install: chromium-family browser already present, skipping flatpak install"
else
	echo "install: installing $BROWSER_ID (flatpak --user)"
	flatpak remote-add --user --if-not-exists flathub \
		https://dl.flathub.org/repo/flathub.flatpakrepo
	flatpak install --user -y flathub "$BROWSER_ID"
fi

install -m 0755 "$SRC/survey-kiosk.sh" "$BIN/survey-kiosk"
install -m 0644 "$SRC/survey-kiosk.svg" "$ICONS/survey-kiosk.svg"

cat > "$APPS/survey-kiosk.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Survey (Rig)
Comment=Open the body-worn survey UI full-screen
Exec=$BIN/survey-kiosk
Icon=survey-kiosk
Terminal=false
Categories=Network;Utility;
Keywords=kismet;wifi;survey;rig;
EOF

command -v update-desktop-database >/dev/null 2>&1 && \
	update-desktop-database "$APPS" >/dev/null 2>&1 || true

echo
echo "install: done."
echo "  launcher : $BIN/survey-kiosk"
echo "  desktop  : $APPS/survey-kiosk.desktop  (shows as 'Survey (Rig)')"
echo
echo "desktop mode : launch 'Survey (Rig)' from the app menu."
echo "game mode    : Steam -> Add a Non-Steam Game -> browse to"
echo "               $BIN/survey-kiosk  (set the file filter to 'All Files')."
echo
echo "make sure \$HOME/.local/bin is on PATH for terminal use:"
echo "  echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.bashrc"
