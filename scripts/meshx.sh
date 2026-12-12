#!/bin/sh
# Formula/meshx.rb for a meshx CLI release (meshx-org/meshx, tags meshx-v<version>), from the
# release's binaries: each target's URL and SHA-256. update.yml runs it for each release; by hand:
#
#   gh release download meshx-v0.2.0 -R meshx-org/meshx -D tmp \
#     -p 'meshx-*-apple-darwin' -p 'meshx-*-unknown-linux-musl'
#   scripts/meshx.sh meshx-v0.2.0 tmp > Formula/meshx.rb
set -eu
tag=${1:?usage: scripts/meshx.sh <tag> <binaries dir>}
binaries=${2:?usage: scripts/meshx.sh <tag> <binaries dir>}
repo=meshx-org/meshx
base="https://github.com/$repo/releases/download/$tag"
version=${tag#meshx-v}

sum() {
	file="$binaries/meshx-$1"
	[ -f "$file" ] || { echo "formula: no $file" >&2; exit 1; }
	if command -v sha256sum > /dev/null 2>&1; then sha256sum "$file" | cut -d' ' -f1; else shasum -a 256 "$file" | cut -d' ' -f1; fi
}

# each target's url, sha256 and install: the release's assets are the bare binaries
target() {
	cat <<EOF
      url "$base/meshx-$1"
      sha256 "$(sum "$1")"

      define_method(:install) do
        bin.install "meshx-$1" => "meshx"
      end
EOF
}

cat <<EOF
# Written by scripts/meshx.sh for $tag (update.yml): do not edit by hand.
class Meshx < Formula
  desc "MeshX CLI for developing and deploying Wasm components"
  homepage "https://github.com/$repo"
  version "$version"
  license "Apache-2.0"

  on_macos do
    on_arm do
$(target aarch64-apple-darwin)
    end
    on_intel do
$(target x86_64-apple-darwin)
    end
  end

  on_linux do
    on_arm do
$(target aarch64-unknown-linux-musl)
    end
    on_intel do
$(target x86_64-unknown-linux-musl)
    end
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/meshx --version")
  end
end
EOF
