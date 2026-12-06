#!/usr/bin/env bash
# TomOS XFCE build/install entry point, matching the Hyperland repo workflow.
set -Eeuo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE"
if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
  cat <<'HELP'
TomOS XFCE build
  bash install.sh          build the XFCE live ISO
  bash install.sh check    check host prerequisites
  bash install.sh clean    remove the build workspace
Environment:
  TOMOS_SUITE=resolute       Ubuntu archive suite
  TOMOS_RELEASE=26.04        Ubuntu Base archive release
  TOMOS_HYPERLAND_REF=main   Hyperland branding source ref (pin a SHA for releases)
  TOMOS_TDM_REF=main         TDM source ref (pin a SHA for releases)
HELP
  exit 0
fi
exec bash "$HERE/build.sh" "${1:-all}"
