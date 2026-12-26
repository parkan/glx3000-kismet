#!/bin/sh
# feed iw scan results into kismet's scan report API
# runs in a loop, posting all visible APs every $INTERVAL seconds

KISMET_URL="http://127.0.0.1:2501"
KISMET_AUTH="survey:survey"
SOURCE_UUID="44444444-0000-0000-0000-000000000000"
SOURCE_NAME="iw-scan-feeder"
INTERVAL="${SCAN_INTERVAL:-10}"

# wait for kismet to come up
wait_for_kismet() {
	i=0; while [ "$i" -lt 30 ]; do i=$((i + 1))
		curl -s -u "$KISMET_AUTH" "$KISMET_URL/system/status.json" >/dev/null 2>&1 && return 0
		sleep 1
	done
	echo "kismet not responding after 30s" >&2
	return 1
}

# parse iw scan output into kismet scan_report json
# reads from stdin, writes json to stdout
#
# iw prints the SSID already escaped (\xNN for non-printables, \\ for a
# backslash), so backslashes are routine here, not exotic. we pass iw's
# rendering through verbatim, which means every backslash and quote has to be
# json-escaped. done char by char because gsub's backslash handling in the
# replacement differs between busybox awk and gawk.
parse_iw_scan() {
	awk -v name="$SOURCE_NAME" -v uuid="$SOURCE_UUID" '
	function esc(s,    out, i, c) {
		out = ""
		for (i = 1; i <= length(s); i++) {
			c = substr(s, i, 1)
			if (c == "\\" || c == "\"") out = out "\\" c
			else out = out c
		}
		return out
	}
	function emit() {
		if (bssid == "") return
		if (n++) printf ","
		printf "{\"bssid\":\"%s\"", bssid
		if (ssid != "") printf ",\"ssid\":\"%s\"", esc(ssid)
		if (freq != "") printf ",\"freqkhz\":%d", freq * 1000
		if (signal != "") printf ",\"signal\":%d", signal
		if (chan != "") printf ",\"channel\":\"%s\"", chan
		printf "}"
	}
	BEGIN { printf "{\"source_name\":\"%s\",\"source_uuid\":\"%s\",\"reports\":[", esc(name), esc(uuid) }
	/^BSS / {
		emit()
		ssid = ""; freq = ""; signal = ""; chan = ""
		gsub(/[()].*/, "", $2)
		bssid = toupper($2)
	}
	/^[ \t]*freq:/ { freq = $2 }
	/^[ \t]*signal:/ { signal = int($2) }
	# take the rest of the line, not the fields -- field splitting would
	# collapse runs of spaces inside the name
	/^[ \t]*SSID:/ { ssid = $0; sub(/^[ \t]*SSID: ?/, "", ssid) }
	/DS Parameter set: channel/ { chan = $NF }
	/primary channel:/ { if (chan == "") chan = $NF }
	END { emit(); printf "]}" }
	'
}

# get list of wireless interfaces
get_interfaces() {
	iw dev 2>/dev/null | awk '/Interface/ { print $2 }'
}

# allow sourcing for tests without running the main loop
[ "${IW_SCAN_FEEDER_SOURCED:-}" = 1 ] && return 0 2>/dev/null

wait_for_kismet || exit 1

while true; do
	scan_output=""
	for iface in $(get_interfaces); do
		result=$(iw dev "$iface" scan 2>&1)
		if [ -n "$result" ]; then
			scan_output="${scan_output}${result}
"
		fi
	done

	if [ -n "$scan_output" ]; then
		printf '%s\n' "$scan_output" | parse_iw_scan | \
			curl -s -u "$KISMET_AUTH" \
				-X POST "$KISMET_URL/phy/phy80211/scan/scan_report.cmd" \
				-H "Content-Type: application/json" \
				-d @- >/dev/null 2>&1
	fi

	sleep "$INTERVAL"
done
