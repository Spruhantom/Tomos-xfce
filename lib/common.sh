#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
: "${TOMOS_HYPERLAND_REF:=main}"
: "${TOMOS_TDM_REF:=main}"
: "${TOMOS_ARCH:=amd64}"
: "${TOMOS_SUITE:=resolute}"
: "${TOMOS_MIRROR:=http://archive.ubuntu.com/ubuntu}"

log(){ printf '\033[1;36m[TOMOS XFCE]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; exit 1; }
require_rootless_tools(){
  local missing=() tool
  for tool in git curl sudo tar xorriso grub-mkrescue mksquashfs rsync sha256sum rsvg-convert; do
    command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
  done
  (("${#missing[@]}" == 0)) || die "Missing host tools: ${missing[*]}. See README.md."
  [[ "$(uname -m)" == x86_64 ]] || die "The first build target is x86_64/amd64."
}
