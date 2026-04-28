#!/bin/bash
# Desktop manual-export trigger.
# Double-click in Finder → opens Terminal → runs the export script
# → "Done. Press any key to close." → closes the window.
# First-run requires Gatekeeper override (right-click → Open).
export PATH="/opt/homebrew/bin:$PATH"
echo "Exporting screenpipe data to Obsidian..."
"$HOME/Applications/screenpipe-export.sh"
echo ""
echo "Done. Press any key to close."
read -n 1
osascript -e 'tell application "Terminal" to close (every window whose frontmost is true)' &
exit 0
