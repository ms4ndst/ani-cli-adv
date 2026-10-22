#!/bin/sh
# Smoke test for the favorites helpers of ani-cli-adv (no network, no player).
# Runs the real functions extracted from the script and validates add/remove
# behavior and file format.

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

favorites_file="$tmpdir/favorites"
: >"\$favorites_file" 2>/dev/null || :
touch "\$favorites_file"
anime_id="abc"; anime_title="Dummy (12 episodes)"

fail() { echo "FAIL: \$*" >&2; exit 1; }
assert_lines() {
    expected="\$1"; file="\$2"
    c=\$(wc -l <"\$file" | tr -d '[:space:]')
    [ "\$c" = "\$expected" ] || fail "expected \$expected lines, got \$c"
}

# Add once
add_favorite_current
f1=\$(cut -f1 "\$favorites_file" | tr -d '\r')
f2=\$(cut -f2 "\$favorites_file" | tr -d '\r')
[ "\$f1" = "abc" ] || fail "id field mismatch: \$f1"
[ "\$f2" = "Dummy (12 episodes)" ] || fail "title field mismatch: \$f2"
assert_lines 1 "\$favorites_file"

# Add again (should not duplicate)
add_favorite_current
assert_lines 1 "\$favorites_file"

# List
[ "\$(list_favorites)" = "abc	Dummy (12 episodes)" ] || fail "list_favorites output mismatch"

# Remove
remove_favorite_current
[ ! -s "\$favorites_file" ] || fail "favorites file not empty after removal"
[ -z "\$(list_favorites)" ] || fail "list_favorites not empty after removal"

# Remove a different id (no-op)
remove_favorite_current

echo "OK: smoke-favorites passed"
DRIVER

sh "$WRAPPER"
