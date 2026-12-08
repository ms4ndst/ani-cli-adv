#!/data/data/com.termux/files/usr/bin/sh
# ani-cli-adv installer for Android (Termux)
#
# Usage:
#   sh install-android.sh                    install from GitHub (master branch)
#   ANI_CLI_ADV_BRANCH=dev sh install-android.sh    install from another branch
#   sh install-android.sh /path/to/ani-cli-adv       install a local file instead
#
# One-liner (downloads and runs this script):
#   curl -fsSL https://raw.githubusercontent.com/ms4ndst/ani-cli-adv/master/install-android.sh | sh
#
# After the script finishes, complete the one-time mpv setup printed at the end.

set -e

repo="ms4ndst/ani-cli-adv"
branch="${ANI_CLI_ADV_BRANCH:-master}"

if [ -z "$TERMUX_VERSION" ]; then
    echo "error: this installer must be run inside Termux (TERMUX_VERSION is not set)"
    exit 1
fi

bin="$PREFIX/bin/ani-cli-adv"

echo "==> Updating package lists"
pkg update -y

echo "==> Installing dependencies (this can take a few minutes)"
pkg install -y curl fzf ffmpeg yt-dlp termux-am patch

echo "==> Requesting shared-storage access (approve the dialog if it appears)"
termux-setup-storage || true
if [ ! -d "$HOME/storage/shared" ]; then
    echo "warning: storage access was not granted."
    echo "warning: without it, downloads to shared storage and the mpv referrer"
    echo "warning: config will not work. Run 'termux-setup-storage' later to retry."
fi

if [ -n "$1" ]; then
    echo "==> Installing ani-cli-adv from $1"
    cp "$1" "$bin"
else
    echo "==> Downloading ani-cli-adv (branch: $branch)"
    curl -fsSL "https://raw.githubusercontent.com/$repo/$branch/ani-cli-adv" -o "$bin"
fi
chmod 755 "$bin"

echo "==> Installed: $("$bin" -V)"

cat <<'EOF'

==> One-time player setup (manual, mpv only):
    1. Install the mpv app from Google Play or F-Droid (package: is.xyz.mpv).
       Alternatively use VLC with 'ani-cli-adv -v' - but VLC cannot send the
       referrer some streams require, so mpv is recommended.
    2. Open mpv > Settings > Advanced > Edit mpv.conf and add this line:
           include="/storage/emulated/0/mpv/mpv.config.mp4"
    3. Give both mpv and Termux storage ("Photos and videos") permission.
       In mpv, the prompt appears when using the "file picker (legacy)" option.

==> Done. Start it with: ani-cli-adv
EOF
