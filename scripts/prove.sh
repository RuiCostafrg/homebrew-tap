#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../proofs"
pdd-kit tool lean install
if grep -nE '\b(sorry|admit|native_decide|axiom)\b' ./*.lean; then
  echo 'Unexpected proof bypass or axiom in the model' >&2
  exit 1
fi
lake --wfail build
python3 -I ../scripts/check-lean-metadata.py
python3 -I ../scripts/check-lean-install.py
