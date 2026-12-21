#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
exec python3 package/release.py "$@"
