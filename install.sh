#!/bin/sh
# Published preview installer. Update the version and pinned archive hashes together
# only after release qualification. No sudo, shell profile edits, or repository edits.
set -eu
umask 077
tag=v0.2.0-beta.1
repo=https://github.com/sajimoraofficial/Sajimora
case "$(uname -s):$(uname -m)" in
  Linux:x86_64|Linux:amd64)
    target=x86_64-unknown-linux-gnu
    expected=4bd44ebac1b289656647eb9ed27a85cd657f85162e7be02e05ea00fd7a876272 ;;
  Darwin:x86_64)
    target=x86_64-apple-darwin
    expected=b1e561a221d433645a03f41de30516183ad206b63611174c750642e3c3b9a173 ;;
  Darwin:arm64)
    target=aarch64-apple-darwin
    expected=d4d292e39a0be4f9e55b9630baee91fbb7db263bf163ba8d7889c91b118f03b4 ;;
  *) printf 'Unsupported OS/CPU. See %s/releases/tag/%s\n' "$repo" "$tag" >&2; exit 1 ;;
esac
: "${HOME:?HOME must be set}"
base="$HOME/.local/share/sajimora/releases"
dest="$base/$tag"
mkdir -p "$base"
lock="$base/.install-$tag.lock"
if ! mkdir "$lock" 2>/dev/null; then
  echo "Another installation may be active. Check $lock before retrying." >&2
  exit 1
fi
tmp=
cleanup() {
  if [ -n "$tmp" ]; then rm -rf "$tmp"; fi
  rmdir "$lock" 2>/dev/null || true
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
tmp=$(mktemp -d "$base/.install.XXXXXXXX")
archive="sajimora-$tag-$target.tar.gz"
printf 'Downloading historical preview %s (%s)...\n' "$tag" "$target"
curl --fail --silent --show-error --location --connect-timeout 15 --max-time 180 \
  "$repo/releases/download/$tag/$archive" --output "$tmp/$archive"
if command -v sha256sum >/dev/null 2>&1; then
  actual=$(sha256sum "$tmp/$archive" | awk '{print $1}')
elif command -v shasum >/dev/null 2>&1; then
  actual=$(shasum -a 256 "$tmp/$archive" | awk '{print $1}')
else
  echo "A SHA-256 utility (sha256sum or shasum) is required." >&2; exit 1
fi
if [ "$actual" != "$expected" ]; then
  echo "Release archive checksum mismatch; nothing installed." >&2; exit 1
fi
mkdir "$tmp/bin"
tar -xzf "$tmp/$archive" -C "$tmp/bin"
for b in sajimora sajimora-mcp; do
  if [ ! -f "$tmp/bin/$b" ] || [ -L "$tmp/bin/$b" ]; then
    echo "Expected preview executable missing: $b" >&2; exit 1
  fi
  chmod u+x "$tmp/bin/$b"
done
# Only this pinned historical preview uses two binaries.
if [ -e "$dest" ] || [ -L "$dest" ]; then
  for b in sajimora sajimora-mcp; do
    if [ ! -f "$dest/$b" ] || [ -L "$dest" ] || ! cmp -s "$tmp/bin/$b" "$dest/$b"; then
      echo "Existing install differs: $dest. Refusing to overwrite." >&2; exit 1
    fi
  done
else
  mv "$tmp/bin" "$dest"
fi
"$dest/sajimora" --version
"$dest/sajimora-mcp" --version
printf 'Installed verified historical preview at %s\n' "$dest"
printf 'Add that directory to PATH for your session, or use the absolute executable paths.\n'
printf 'No shell profiles, editor settings or repositories were changed.\n'
