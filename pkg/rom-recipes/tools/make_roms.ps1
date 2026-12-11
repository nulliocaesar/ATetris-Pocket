# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 nulliocaesar
# Build atetris.rom from the MAME ROM set with ORCA (Open ROM Conversion
# Assistant): https://github.com/opengateware/tools-orca
#
#   1. Put atetris.zip (MAME set "atetris") in pkg\rom-recipes\roms\
#   2. Run this script
#   3. Copy Assets\atetris\common\atetris.rom to the same path on your SD card
$base = Resolve-Path "$(Split-Path -Parent $MyInvocation.MyCommand.Path)\.."
$fileNames = Get-ChildItem -Path "$base\xml" -Recurse -Include *.mra

try {
    foreach ($f in $fileNames) {
        Write-Host "Converting $($f.FullName) ..."
        orca.exe -z "$base\roms" -O "$base\Assets\atetris\common" $f.FullName
    }
} catch {
    Write-Host "Error: $($_.Exception.Message)"
    exit 1
} finally {
    Write-Host "Done."
    Write-Host "Copy your rom files to Assets/atetris/common"
    timeout /t 10
}

exit 0
