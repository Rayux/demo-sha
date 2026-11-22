#!/bin/zsh
# Run by an iPhone NFC Shortcut over SSH ("Run Script Over SSH"):
#   zsh ~/shadowing/scripts/kage-tap.sh "The Promised Neverland"
#
# First tap: plays that series with Play Full in Safari, resuming where you were.
# Each extra tap within KAGE_TAP_WINDOW seconds (default 10) skips one more episode.
# A tag for another series starts that series instead.
#
# It reuses the open Kage tab in Safari, so repeated taps never stack up tabs.
# The first run over SSH makes macOS ask on the Mac's screen to let it control
# Safari; click Allow once.
#
# KAGE_URL changes the site (default: the Cloudflare address).
# KAGE_TAP_DRY_RUN=1 prints the address instead of opening Safari.

series="${1:-The Promised Neverland}"
site="${KAGE_URL:-https://kage-shadowing.shadowing123.workers.dev}"
site="${site%/}"
window="${KAGE_TAP_WINDOW:-10}"
state_file="${KAGE_TAP_STATE:-$HOME/.kage-tap}"
now=$(date +%s)

count=1
seq=$now
if [[ -f $state_file ]]; then
  IFS=$'\t' read -r last_time last_series last_count last_seq < "$state_file"
  if [[ $last_series == "$series" && $last_time == <-> && $last_count == <-> ]] && (( now - last_time <= window )); then
    count=$(( last_count + 1 ))
    seq=$last_seq
  fi
fi
printf '%s\t%s\t%s\t%s\n' "$now" "$series" "$count" "$seq" > "$state_file"

encoded=$(osascript -l JavaScript -e 'function run(argv) { return encodeURIComponent(argv[0]) }' "$series")
url="$site/?autoplay=1&series=$encoded&tap=$count&seq=$seq"

if [[ -n $KAGE_TAP_DRY_RUN ]]; then
  print -r -- "$url"
  exit 0
fi

osascript - "$site" "$url" <<'APPLESCRIPT'
on run argv
  set site to item 1 of argv
  set target to item 2 of argv
  tell application "Safari"
    repeat with w in windows
      try
        repeat with t in tabs of w
          set address to URL of t
          if address is not missing value and address starts with site then
            set URL of t to target
            set current tab of w to t
            return "Reused the open Kage tab."
          end if
        end repeat
      end try
    end repeat
    if (count of windows) is 0 then
      make new document with properties {URL:target}
    else
      tell window 1 to set current tab to (make new tab with properties {URL:target})
    end if
    return "Opened Kage in a new tab."
  end tell
end run
APPLESCRIPT
