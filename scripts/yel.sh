#!/usr/bin/env bash
# Formula/yel.rb for a yel release (meshx-org/yel), from the release's archives: each target's URL
# and SHA-256. update.yml runs it for each release; by hand:
#
#   gh release download pre-alpha-3 -R meshx-org/yel -D tmp -p 'yel-*.tar.gz'
#   scripts/yel.sh pre-alpha-3 tmp > Formula/yel.rb
set -euo pipefail
shopt -s inherit_errexit

tag="${1:?usage: scripts/yel.sh <tag> <archives dir>}"
archives="${2:?usage: scripts/yel.sh <tag> <archives dir>}"
repo="meshx-org/yel"
base="https://github.com/${repo}/releases/download/${tag}"

# each target's archive's SHA-256
declare -A sha
for target in darwin-arm64 darwin-x64 linux-arm64 linux-x64
do
  file="${archives}/yel-${target}.tar.gz"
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
  sha["${target//-/_}"]="${sum%% *}"
done

cat <<EOF
# Written by scripts/yel.sh for ${tag} (update.yml): do not edit by hand.
class Yel < Formula
  desc "Compiler for the yel programming language"
  homepage "https://github.com/${repo}"
  version "${tag}"
  license "MIT"

  on_macos do
    on_arm do
      url "${base}/yel-darwin-arm64.tar.gz"
      sha256 "${sha[darwin_arm64]}"
    end
    on_intel do
      url "${base}/yel-darwin-x64.tar.gz"
      sha256 "${sha[darwin_x64]}"
    end
  end

  on_linux do
    on_arm do
      url "${base}/yel-linux-arm64.tar.gz"
      sha256 "${sha[linux_arm64]}"
    end
    on_intel do
      url "${base}/yel-linux-x64.tar.gz"
      sha256 "${sha[linux_x64]}"
    end
  end

  def install
    # the archive whole (yelc reads its runtime beside it), and in bin/ a script for each tool
    # that names that home
    libexec.install Dir["*"]
    %w[yelc yel-lsp].each do |tool|
      (bin/tool).write_env_script libexec/"bin"/tool, YEL_HOME: libexec
    end
  end

  test do
    assert_match "yelc", shell_output("#{bin}/yelc --version")
    (testpath/"hello.yel").write "main: func() { print(\\"hello\\\\n\\"); }\\n"
    system bin/"yelc", "hello.yel", "hello.c"
    libs = %W[#{libexec}/build/yel.o #{libexec}/build/libuv.a -lm -lpthread]
    libs += %w[-ldl -lrt] if OS.linux?
    system ENV.cc, "-I#{libexec}/runtime", "-I#{libexec}/runtime/libuv/include", "hello.c", *libs, "-o", "hello"
    assert_equal "hello\\n", shell_output("./hello")
  end
end
EOF
