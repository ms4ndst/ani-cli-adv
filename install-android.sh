#!/data/data/com.termux/files/usr/bin/sh
# ani-cli-adv installer for Android (Termux)
#
# Usage:
#   sh install-android.sh                    full install (deps + mpv app + script)
#   ANI_CLI_ADV_MPV=0 sh install-android.sh  skip the mpv app install
#   ANI_CLI_ADV_BRANCH=dev sh install-android.sh    install script from another branch
#   sh install-android.sh /path/to/ani-cli-adv       install a local file instead
#
# One-liner (downloads and runs this script):
#   curl -fsSL https://raw.githubusercontent.com/ms4ndst/ani-cli-adv/master/install-android.sh | sh
#
# Two steps stay manual (by Android design, see the end of the script):
#   - confirming the mpv APK install (one tap in the system installer)
#   - adding the include line to mpv's config (mpv > Settings > Advanced > Edit mpv.conf)

set -e

# Pipe safety: when run as "curl ... | sh", stdin is the script itself and
# cannot be rewound. Any command that reads stdin (pkg/apt during update)
# would consume unread script bytes and break parsing mid-file
# (e.g. dash's: syntax error: "fi" unexpected). Buffer the whole script
# into a temp file and re-exec from there.
if [ -p /dev/stdin ] && [ -z "$ANI_CLI_ADV_INSTALLER_BUF" ]; then
    _tmp="$(mktemp)"
    cat > "$_tmp"
    ANI_CLI_ADV_INSTALLER_BUF=1 exec sh "$_tmp" "$@"
fi
[ -n "${ANI_CLI_ADV_INSTALLER_BUF:-}" ] && [ "${ANI_CLI_ADV_INSTALLER_BUF}" != 1 ] && trap 'rm -f "${ANI_CLI_ADV_INSTALLER_BUF}"' EXIT

repo="ms4ndst/ani-cli-adv"
branch="${ANI_CLI_ADV_BRANCH:-master}"
install_mpv="${ANI_CLI_ADV_MPV:-1}"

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
    echo "warning: without it, downloads to shared storage, the mpv app install"
    echo "warning: and the mpv referrer config will not work."
    echo "warning: Run 'termux-setup-storage' later to retry."
    [ "$install_mpv" = 1 ] && install_mpv=0
fi

# the system package installer can only read files from shared storage
downloads_dir="$HOME/storage/downloads"
[ -d "$downloads_dir" ] || downloads_dir="$HOME/storage/shared/Download"

if [ "$install_mpv" = 1 ] && [ -d "$downloads_dir" ]; then
    echo "==> Downloading the mpv app (~34 MB, arm64)"
    mpv_url="$(curl -fsSL https://api.github.com/repos/mpv-android/mpv-android/releases/latest |
        grep -oE 'https://[^"]*app-default-arm64-v8a-release\.apk' | head -n 1)"
    if [ -z "$mpv_url" ]; then
        echo "warning: could not resolve the mpv release URL - skipping mpv install."
        echo "warning: Install the mpv app from Google Play or F-Droid instead."
    else
        mpv_apk="$downloads_dir/mpv-release.apk"
        curl -fsSL -o "$mpv_apk" "$mpv_url"
        echo "==> Launching the system installer - tap 'Install' (allows installs from"
        echo "==> Termux if Android asks, then confirm)"
        echo "==> If mpv is already installed (Play Store, F-Droid), tap Cancel instead:"
        echo "==> Android refuses to replace a differently-signed install, and your"
        echo "==> existing mpv works with ani-cli-adv as-is."
        termux-open --content-type application/vnd.android.package-archive "$mpv_apk"
        echo "==> mpv APK saved at: $mpv_apk"
    fi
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

==> One-time player setup (manual):
    1. Open mpv > Settings > Advanced > Edit mpv.conf and add this line
       (the quotes are required - mpv silently ignores the setting without them):

           include="/storage/emulated/0/mpv/mpv.config.mp4"

    2. Give both mpv and Termux storage ("Photos and videos") permission.
       In mpv, the prompt appears when using the "file picker (legacy)" option.

    3. This cannot be automated from Termux: the config file lives in mpv's
       private app sandbox, which Android does not let other apps write.

==> Done. Start it with: ani-cli-adv
EOF
