#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if command -v powershell.exe >/dev/null 2>&1; then
    POWERSHELL="$(command -v powershell.exe)"
elif command -v powershell >/dev/null 2>&1; then
    POWERSHELL="$(command -v powershell)"
else
    echo "PowerShell Windows tidak ditemukan. Jalankan skrip ini dari Git Bash atau lingkungan Windows yang menyediakan powershell.exe." >&2
    exit 1
fi

"$POWERSHELL" -NoProfile -ExecutionPolicy Bypass -File "$SCRIPT_DIR/setup-path.ps1"
