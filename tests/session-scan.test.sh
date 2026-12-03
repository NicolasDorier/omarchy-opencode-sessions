#!/usr/bin/env bash
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/state" "$tmp/proc/100" "$tmp/proc/101"

write_stat() {
  local pid="$1" name="$2" ppid="$3" start="$4"
  printf '%s (%s) S %s 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 %s 0\n' \
    "$pid" "$name" "$ppid" "$start" > "$tmp/proc/$pid/stat"
}

write_stat 100 opencode 101 200
write_stat 101 terminal 1 100

cat > "$tmp/state/100.json" <<'JSON'
{"version":1,"pid":100,"startTime":"200","project":"repo","title":"Stored title","state":"attention","stateChangedAt":300}
JSON
cat > "$tmp/state/999.json" <<'JSON'
{"version":1,"pid":999,"startTime":"1","project":"stale","title":"Stale","state":"idle"}
JSON

cat > "$tmp/hyprctl" <<'SH'
#!/usr/bin/env bash
printf '%s\n' '[{"pid":101,"address":"0xabc","title":"OC | Live title"}]'
SH
chmod +x "$tmp/hyprctl"

result="$(
  OPENCODE_SESSIONS_STATE_DIR="$tmp/state" \
  OPENCODE_SESSIONS_PROC_ROOT="$tmp/proc" \
  OPENCODE_SESSIONS_HYPRCTL="$tmp/hyprctl" \
  "$root/scripts/session-scan" --switcher-state "$tmp/switcher"
)"

jq -e 'length == 1' <<< "$result" >/dev/null
jq -e '.[0] == {pid:100,startTime:"200",project:"repo",title:"Live title",state:"attention",stateChangedAt:300,address:"0xabc"}' \
  <<< "$result" >/dev/null
[[ ! -e "$tmp/state/999.json" ]]

# The data-only bridge round-trips control characters, percent signs and UTF-8,
# and retains separate processes even when they share one terminal client.
mkdir -p "$tmp/proc/102"
write_stat 102 opencode 101 201
cat > "$tmp/state/102.json" <<'JSON'
{"version":1,"pid":102,"startTime":"201","title":"Second TUI","state":"busy"}
JSON
cat > "$tmp/hyprctl" <<'SH'
#!/usr/bin/env bash
printf '%s\n' '[{"pid":101,"address":"0xabc","title":"OC | <img src=\"no\"> 日本語\t100%\nnext"}]'
SH
OPENCODE_SESSIONS_STATE_DIR="$tmp/state" \
OPENCODE_SESSIONS_PROC_ROOT="$tmp/proc" \
OPENCODE_SESSIONS_HYPRCTL="$tmp/hyprctl" \
  "$root/scripts/session-scan" --switcher-state "$tmp/switcher" > "$tmp/result"
node - "$tmp/switcher" <<'JS'
const fs = require("node:fs");
const assert = require("node:assert/strict");
const [timestamp, ...rows] = fs.readFileSync(process.argv[2], "utf8").trimEnd().split("\n");
assert.ok(Math.abs(Date.now() / 1000 - Number(timestamp)) < 5);
const records = rows.map(line => line.split("\t").map(decodeURIComponent));
assert.equal(records.length, 2);
assert.deepEqual(records.map(row => row.slice(0, 3)), [["100", "200", "0xabc"], ["102", "201", "0xabc"]]);
assert.equal(records[0][3], '<img src="no"> 日本語\t100%\nnext');
assert.equal(records[0][4], "attention");
assert.equal(records[1][4], "busy");
JS
jq -e 'length == 2' "$tmp/result" >/dev/null

printf 'session-scan tests passed\n'
