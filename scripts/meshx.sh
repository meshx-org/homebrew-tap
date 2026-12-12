#!/usr/bin/env bash
# Formula/meshx.rb for a meshx CLI release (meshx-org/meshx, tags meshx-v<version>), from the
# release's binaries: each target's URL and SHA-256. update.yml runs it for each release; by hand:
#
#   gh release download meshx-v0.2.0 -R meshx-org/meshx -D tmp \
#     -p 'meshx-*-apple-darwin' -p 'meshx-*-unknown-linux-musl'
#   scripts/meshx.sh meshx-v0.2.0 tmp > Formula/meshx.rb
set -euo pipefail
shopt -s inherit_errexit

tag="${1:?usage: scripts/meshx.sh <tag> <binaries dir>}"
binaries="${2:?usage: scripts/meshx.sh <tag> <binaries dir>}"
repo="meshx-org/meshx"
base="https://github.com/${repo}/releases/download/${tag}"
version="${tag#meshx-v}"

# each target's url, sha256 and install (the release's assets are the bare binaries)
declare -A block
for target in aarch64-apple-darwin x86_64-apple-darwin aarch64-unknown-linux-musl x86_64-unknown-linux-musl
do
  file="${binaries}/meshx-${target}"
  if [[ ! -f "${file}" ]]
  then
    echo "formula: no ${file}" >&2
    exit 1
  fi
  if command -v sha256sum >/dev/null 2>&1
  then
    sum="$(sha256sum "${file}")"
  else
    sum="$(shasum -a 256 "${file}")"
  fi
  printf -v "block[${target//-/_}]" '      url "%s"\n      sha256 "%s"\n\n      define_method(:install) do\n        bin.install "%s" => "meshx"\n      end' \
    "${base}/meshx-${target}" "${sum%% *}" "meshx-${target}"
done

cat <<EOF
# Written by scripts/meshx.sh for ${tag} (update.yml): do not edit by hand.
class Meshx < Formula
  desc "MeshX CLI for developing and deploying Wasm components"
  homepage "https://github.com/${repo}"
  version "${version}"
  license "Apache-2.0"

  on_macos do
    on_arm do
${block[aarch64_apple_darwin]}
    end
    on_intel do
${block[x86_64_apple_darwin]}
    end
  end

  on_linux do
    on_arm do
${block[aarch64_unknown_linux_musl]}
    end
    on_intel do
${block[x86_64_unknown_linux_musl]}
    end
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/meshx --version")
  end
end
EOF
