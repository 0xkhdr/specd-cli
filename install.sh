#!/bin/sh
# Install or update specd to the latest release.
#
#   curl -fsSL https://raw.githubusercontent.com/0xkhdr/specd-cli/main/install.sh | sh
#
# Downloads the published binary for this platform, verifies it against the
# release SHA256SUMS, and installs it into a directory that a non-interactive
# shell already searches, so an agent host needs no profile or PATH edit.
#
# Environment:
#   SPECD_VERSION  tag to install, with or without the leading v (default: latest)
#   SPECD_BIN_DIR  install directory (default: /usr/local/bin, else ~/.local/bin)

set -eu

REPO=0xkhdr/specd-cli

die() { echo "specd install: $*" >&2; exit 1; }

# Release assets are named for GOOS/GOARCH. Only the platforms the release
# workflow publishes a POSIX binary for are installable here; windows/amd64 is
# published but is not reachable from this script.
os=$(uname -s)
case "$os" in
  Linux) os=linux ;;
  Darwin) os=darwin ;;
  *) die "unsupported operating system '$os'; download a binary from https://github.com/$REPO/releases" ;;
esac

arch=$(uname -m)
case "$arch" in
  x86_64 | amd64) arch=amd64 ;;
  aarch64 | arm64) arch=arm64 ;;
  *) die "unsupported architecture '$arch'; download a binary from https://github.com/$REPO/releases" ;;
esac

asset="specd_${os}_${arch}"

if [ -n "${SPECD_VERSION:-}" ]; then
  version="v${SPECD_VERSION#v}"
  base="https://github.com/$REPO/releases/download/$version"
else
  # The /latest/download/ redirect resolves the newest tag without an API call,
  # so this path is not subject to the unauthenticated API rate limit.
  base="https://github.com/$REPO/releases/latest/download"
fi

command -v curl >/dev/null 2>&1 || die "curl is required"

# Prefer a directory that is on the default PATH of a non-interactive shell.
# ~/.local/bin is only there when a shell profile put it there, which is exactly
# the configuration this script exists to avoid, so it is the fallback.
sudo=
if [ -n "${SPECD_BIN_DIR:-}" ]; then
  bin_dir="$SPECD_BIN_DIR"
elif [ -w /usr/local/bin ]; then
  bin_dir=/usr/local/bin
elif command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
  bin_dir=/usr/local/bin
  sudo=sudo
else
  bin_dir="$HOME/.local/bin"
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT INT TERM

echo "specd install: downloading $asset"
curl -fsSL --proto '=https' --tlsv1.2 -o "$tmp/$asset" "$base/$asset" ||
  die "no published binary at $base/$asset"
curl -fsSL --proto '=https' --tlsv1.2 -o "$tmp/SHA256SUMS" "$base/SHA256SUMS" ||
  die "no SHA256SUMS at $base/SHA256SUMS"

# A binary that does not match the checksums published beside it is not the
# release, whatever it is. Refuse rather than install it.
if command -v sha256sum >/dev/null 2>&1; then
  (cd "$tmp" && sha256sum -c SHA256SUMS --ignore-missing >/dev/null) ||
    die "checksum mismatch for $asset"
elif command -v shasum >/dev/null 2>&1; then
  want=$(awk -v a="$asset" '$2 == a || $2 == "*" a { print $1 }' "$tmp/SHA256SUMS")
  [ -n "$want" ] || die "SHA256SUMS has no entry for $asset"
  got=$(shasum -a 256 "$tmp/$asset" | awk '{print $1}')
  [ "$want" = "$got" ] || die "checksum mismatch for $asset"
else
  die "sha256sum or shasum is required to verify the download"
fi

mkdir -p "$bin_dir" 2>/dev/null || $sudo mkdir -p "$bin_dir" ||
  die "cannot create $bin_dir"
chmod +x "$tmp/$asset"
# install(1) replaces the target in one step, so a running specd is never a
# half-written file.
$sudo install -m 755 "$tmp/$asset" "$bin_dir/specd" ||
  die "cannot write $bin_dir/specd"

reported=$("$bin_dir/specd" --version) || die "installed binary does not run"
echo "specd install: $reported -> $bin_dir/specd"

# PATH here is this shell's, which for `curl | sh` is the invoking shell's. It
# is the closest available proxy for what an agent host will inherit.
case ":$PATH:" in
  *":$bin_dir:"*) ;;
  *)
    echo "specd install: $bin_dir is not on PATH." >&2
    echo "specd install: re-run with SPECD_BIN_DIR=/usr/local/bin (needs root), or add it to your shell profile." >&2
    ;;
esac

echo "specd install: an agent host started before this install still has the old PATH; restart it."
