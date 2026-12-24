#!/usr/bin/env bash
set -euo pipefail

export WINEPREFIX="${XDG_DATA_HOME:-$HOME/.local/share}/wineprefixes/ltspice"
export WINEDLLOVERRIDES="winemenubuilder.exe=d"

wine="@wine@"
wineserver="@wineserver@"
winepath="@winepath@"
msi="@msi@"
version="@version@"

ltspice_exe='C:\Program Files\ADI\LTspice\LTspice.exe'
installed_exe="$WINEPREFIX/drive_c/Program Files/ADI/LTspice/LTspice.exe"
version_file="$WINEPREFIX/.ltspice-version"

# Initialize the dedicated prefix on first launch and wait for completion.
if [[ ! -d "$WINEPREFIX" ]]; then
    mkdir -p "$WINEPREFIX"
    "$wine" wineboot -u
    "$wineserver" -w
fi

# Install or upgrade LTspice whenever missing or version changed.
if [[ ! -f "$installed_exe" || "$(cat "$version_file" 2>/dev/null || true)" != "$version" ]]; then
    "$wine" msiexec \
        /i "$msi" \
        /qn \
        /norestart
    "$wineserver" -w
    printf '%s\n' "$version" >"$version_file"
fi

# Convert existing Linux file paths (e.g. from Dolphin %F) to Windows paths.
args=()
for arg in "$@"; do
    if [[ -e "$arg" ]]; then
        args+=("$("$winepath" -w "$arg")")
    else
        args+=("$arg")
    fi
done

exec "$wine" "$ltspice_exe" "${args[@]}"
