#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"
source "$ROOT/lib/common.sh"
require_rootless_tools
mkdir -p "$ROOT/out" "$ROOT/work"
exec bash "$ROOT/lib/build-live.sh" "$@"
