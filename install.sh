#!/usr/bin/env bash
set -euo pipefail
mkdir -p ~/.config/quickshell/shell/subshells ~/.local/bin
cp -a subshells/* ~/.config/quickshell/shell/subshells/
install -m755 ryoku-bar ~/.local/bin/ryoku-bar
echo "✔ Subshell-urile și barele Ryoku RO au fost instalate. Folosește: ryoku-bar --list"
