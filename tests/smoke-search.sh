#!/bin/sh
# End-to-end smoke: verify hianime_search, hianime_episodes, hianime_m3u8 and
# select_quality against the live provider. Exits 0 on success. Run from any cwd.

set -e
SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$SCRIPT_DIR/ani-cli-adv"

# Extract function definitions only (everything up to "# MAIN")
WRAPPER="$(mktemp)"
trap 'rm -f "$WRAPPER"' EXIT
sed -n '1,/^# MAIN$/p' "$SCRIPT" >"$WRAPPER"

# Append a test driver
cat >>"$WRAPPER" <<'DRIVER'

base_api="https://hianime.at"
search_api="${base_api}/search?keyword=%s"
episodes_api="${base_api}/api/theme/episode/list/%s"
servers_api="${base_api}/api/theme/episode/servers?episodeId=%s"
agent="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36"
curl_exe="curl"
cipher_flag=""
mode="sub"
quality="best"

fail() { printf '[FAIL] %s\n' "$*" >&2; exit 1; }
pass() { printf '[ OK ] %s\n' "$*"; }

# 1) hianime_search
results="$(hianime_search naruto)"
[ -z "$results" ] && fail "hianime_search returned nothing"
first_id="$(printf '%s\n' "$results" | head -n1 | cut -f1)"
[ -z "$first_id" ] && fail "could not extract id from search result"
pass "hianime_search: got $(printf '%s\n' "$results" | wc -l | tr -d ' ') results, first id=$first_id"

# 2) hianime_episodes
episode_maps="$(hianime_episodes "$first_id")"
[ -z "$episode_maps" ] && fail "hianime_episodes returned nothing"
pass "hianime_episodes: got $(printf '%s\n' "$episode_maps" | wc -l | tr -d ' ') episodes"

# 3) hianime_m3u8 + select_quality
first_ep="$(printf '%s\n' "$episode_maps" | head -n1 | cut -f2)"
hianime_m3u8 "$first_ep" "$mode" || fail "hianime_m3u8 returned no links"
[ -z "$links" ] && fail "links is empty"
select_quality "$quality"
[ -z "$video_link" ] && fail "select_quality did not set video_link"
pass "hianime_m3u8: got $(printf '%s\n' "$links" | wc -l | tr -d ' ') qualities, video link resolves"

printf 'OK: smoke-search passed\n'
DRIVER

sh "$WRAPPER"
