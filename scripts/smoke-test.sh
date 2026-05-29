#!/usr/bin/env bash
set -euo pipefail

./scripts/build-inline.sh
./scripts/verify-generated.sh
python -m pytest tests
