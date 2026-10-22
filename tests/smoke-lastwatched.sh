#!/bin/sh
# Smoke test for last-watched persistence in ani-cli-adv (no network, no player).
# Runs the real update_history / list_last_played / remove_last_played_current
# functions extracted from the script and validates the file format.

set -e
SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$SCRIPT_DIR/ani-cli-adv"

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

# Extract function definitions only (everything up to "# MAIN")
WRAPPER="$(mktemp)"
trap 'rm -rf "$tmpdir" "$WRAPPER"' EXIT
sed -n '1,/^# MAIN$/p' "$SCRIPT" >"$WRAPPER"

cat >>"$WRAPPER" <<DRIVER

histfile="$tmpdir/ani-hsts"
: >"\$histfile"
last_state_file="$tmpdir/last"
: >"\$last_state_file"

fail() { echo "FAIL: \$*" >&2; exit 1; }
field() { grep "^\$1	" "\$last_state_file" | cut -f"\$2"; }

# Watch episode 7 of one series
anime_id="xyz"; anime_title="Sample Show (24 episodes)"; ep_no="7"
update_history

[ -s "\$last_state_file" ] || fail "last state file not written"
[ "\$(field xyz 1)" = "xyz" ] || fail "id mismatch: \$(field xyz 1)"
[ "\$(field xyz 2)" = "Sample Show (24 episodes)" ] || fail "title mismatch: \$(field xyz 2)"
[ "\$(field xyz 3)" = "7" ] || fail "episode mismatch: \$(field xyz 3)"

# Watch another series
anime_id="abc"; anime_title="Another Show (12 episodes)"; ep_no="3"
update_history

lines=\$(wc -l <"\$last_state_file" | tr -d ' ')
[ "\$lines" = "2" ] || fail "expected 2 lines, got \$lines"

# Update the first series with a new episode
anime_id="xyz"; anime_title="Sample Show (24 episodes)"; ep_no="8"
update_history

lines=\$(wc -l <"\$last_state_file" | tr -d ' ')
[ "\$lines" = "2" ] || fail "expected 2 lines after update, got \$lines"
[ "\$(field xyz 3)" = "8" ] || fail "episode not updated, expected 8, got \$(field xyz 3)"

# list_last_played mirrors the file
[ "\$(list_last_played | wc -l | tr -d ' ')" = "2" ] || fail "list_last_played line count mismatch"

# remove_last_played_current drops the current series
remove_last_played_current
[ -z "\$(field xyz 1)" ] || fail "entry not removed from last played"
[ "\$(field abc 1)" = "abc" ] || fail "unrelated entry was removed"

echo "OK: smoke-lastwatched passed"
DRIVER

sh "$WRAPPER"
