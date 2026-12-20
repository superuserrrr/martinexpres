#!/bin/bash
set -euo pipefail
mkdir -p builds/Portable/licenses
cp package/LEEME.txt builds/Portable/
cp MARTIN-EXPRES/licenses/*.txt builds/Portable/licenses/
cd MARTIN-EXPRES
godot --headless --import
for suite in rails saving intro check; do
  godot --headless -s "res://tests/$suite.gd"
done
godot --headless --export-release "Windows Desktop" "../builds/Portable/MARTIN EXPRES.exe"
cd ..
python3 package/packaging.py
makensis -V2 package/installer.nsi
