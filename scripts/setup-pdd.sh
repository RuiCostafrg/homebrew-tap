#!/usr/bin/env bash
# Linux x64 CI only. Recheck even cached archives before use.
set -euo pipefail
cache="$HOME/.cache/pdd-archives"
mkdir -p "$cache"
cd "$RUNNER_TEMP"
fetch() {
  local archive="$cache/${1##*/}"
  if [[ ! -f "$archive" ]]; then
    curl --proto '=https' --proto-redir '=https' --retry 3 -fsSL "$1" -o "$archive"
  fi
  echo "$2  $archive" | sha256sum --check
  mkdir -p "$3"
  tar -xf "$archive" --strip-components=1 -C "$3"
}
fetch https://nodejs.org/dist/v24.20.0/node-v24.20.0-linux-x64.tar.xz \
  2f2c0da162318f0de47665410c7c8c2ed3d36c8f3105de4bbc61176c70a7cbf2 node
fetch https://github.com/githubnext/pdd-kit/releases/download/0.0.14/pdd-kit-0.0.14-linux-x64.tar.gz \
  6d462302a821f026a0dcdb345d1c297eace6e797ae51c11e7634cc31f365e0ce kit
export PATH="$PWD/node/bin:$PATH"
(cd kit && npm ci --omit=dev --ignore-scripts --no-audit --no-fund)
ln -s "$PWD/kit/bin/pdd-kit.mjs" node/bin/pdd-kit
chmod +x node/bin/pdd-kit
# Preload the smaller zstd distribution. PDD Kit checks Lean's commit and Lake.
export ELAN_HOME="$PWD/elan"
lean="$ELAN_HOME/toolchains/leanprover--lean4---v4.37.0"
fetch https://github.com/leanprover/lean4/releases/download/v4.37.0/lean-4.37.0-linux.tar.zst \
  7b808df6098591a7f3ce1d473e7a6d55043683fc9fb35242db744ce871f25a43 "$lean"
echo "ELAN_HOME=$ELAN_HOME" >> "$GITHUB_ENV"
printf '%s\n' "$PWD/node/bin" "$lean/bin" >> "$GITHUB_PATH"
