#!/bin/sh
# Stages what the desktop app bundles for first-launch provisioning: the nurb
# wheel built from this checkout, a fully pinned hash-locked resolution of its
# dependencies, the committed adapter manifest/lock, and the uv sidecar
# binaries. Runs before every tauri dev/build (wheel and Python lock are cheap
# and must track the checkout); the uv downloads are skipped once present.
#
# Sidecars: both darwin targets when building on a Mac, the host triple
# otherwise. Tauri resolves externalBin per target triple, so a build only
# needs the triples it is actually building for, and each OS builds its own
# bundles anyway.
set -eu

here="$(cd "$(dirname "$0")" && pwd)"
tauri="$here/../src-tauri"
repo="$here/../.."
adapter_runtime="$here/../adapter-runtime"
UV_VERSION=0.12.1

mkdir -p "$tauri/resources" "$tauri/binaries"

rm -f "$tauri/resources"/nurb-*.whl
uv build --wheel --project "$repo" -o "$tauri/resources" >/dev/null 2>&1
uv pip compile "$repo/pyproject.toml" --universal --python-version 3.13 \
  --generate-hashes --no-annotate -q -o "$tauri/resources/requirements.lock"
cp "$adapter_runtime/package.json" "$tauri/resources/adapter-package.json"
cp "$adapter_runtime/package-lock.json" "$tauri/resources/adapter-package-lock.json"

# A Mac release ships both slices; everywhere else the host triple is the one
# being built, and rustc is the authority on what that is (uname cannot tell
# gnu from musl).
case "$(uname -s)" in
  Darwin) triples="aarch64-apple-darwin x86_64-apple-darwin" ;;
  *) triples="$(rustc -vV | awk '/^host:/ { print $2 }')" ;;
esac
[ -n "$triples" ] || { echo "stage: could not tell which target to stage uv for" >&2; exit 1; }

# macOS ships shasum, Linux ships sha256sum; either verifies the download.
if command -v sha256sum >/dev/null 2>&1; then
  checksum() { sha256sum -c - >/dev/null; }
else
  checksum() { shasum -a 256 -c - >/dev/null; }
fi

for triple in $triples; do
  out="$tauri/binaries/uv-$triple"
  [ -x "$out" ] && continue
  echo "stage: downloading uv $UV_VERSION for $triple"
  tmp="$(mktemp -d)"
  base="https://github.com/astral-sh/uv/releases/download/$UV_VERSION"
  curl -fsSL "$base/uv-$triple.tar.gz" -o "$tmp/uv.tar.gz"
  curl -fsSL "$base/uv-$triple.tar.gz.sha256" -o "$tmp/uv.tar.gz.sha256"
  (cd "$tmp" && printf '%s  uv.tar.gz\n' "$(cut -d' ' -f1 uv.tar.gz.sha256)" | checksum)
  tar -xzf "$tmp/uv.tar.gz" -C "$tmp"
  found="$(find "$tmp" -type f -name uv | head -1)"
  [ -n "$found" ] || { echo "stage: uv binary not found in tarball" >&2; exit 1; }
  mv "$found" "$out"
  chmod +x "$out"
  rm -rf "$tmp"
done
