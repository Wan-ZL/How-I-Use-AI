-- Screenpipe Launcher (AppleScript)
--
-- Shows a native dialog to choose recording mode, kills any existing
-- screenpipe process, then starts a new one in Terminal.
--
-- To install:
--   1. Open Script Editor (built into macOS)
--   2. Paste this entire file
--   3. File → Export → Format: Application → save as /Applications/Screenpipe.app
--   4. First launch will require Gatekeeper override (right-click → Open)
--
-- The compiled app is unsigned; macOS will prompt before first run.
-- For a multi-user / shipped app you'd need an Apple Developer ID and notarization.

on run
	set choice to button returned of (display dialog ¬
		"Choose recording mode:" with title ¬
		"Screenpipe" buttons {"Cancel", "Screen Only", "Screen + Audio"} ¬
		default button ¬
		"Screen Only" with icon note)

	if choice is "Cancel" then return

	-- OCR languages: chinese listed FIRST on purpose. Apple Vision's
	-- recognitionLanguages is priority-ordered; putting english first makes
	-- Vision ignore CJK characters. The zh-Hans model handles latin chars
	-- fine, so listing chinese first means both languages are recognized.
	-- Audio: parakeet is english-only, so `-l chinese` won't affect transcription.
	if choice is "Screen Only" then
		set cmd to "screenpipe record --disable-audio -l chinese -l english --retention-days 1"
	else
		set cmd to "screenpipe record -a parakeet -l chinese -l english --retention-days 1"
	end if

	-- Kill any existing screenpipe process, then start the new one in Terminal.
	-- After screenpipe exits (Ctrl+C or otherwise), auto-close the Terminal window.
	set fullCmd to "#!/bin/bash" & linefeed & ¬
		"export PATH=\"/opt/homebrew/bin:$HOME/.local/bin:$PATH\"" & linefeed & ¬
		"pkill -f 'screenpipe.*record' 2>/dev/null; sleep 1" & linefeed & ¬
		"echo 'Starting: " & choice & "'" & linefeed & ¬
		cmd & linefeed & ¬
		"osascript -e 'tell application \"Terminal\" to close (every window whose frontmost is true)' &" & linefeed & ¬
		"exit 0" & linefeed

	set cmdFile to "/tmp/screenpipe-launch.command"
	do shell script "echo " & quoted form of fullCmd & " > " & cmdFile
	do shell script "chmod +x " & cmdFile
	do shell script "open -a Terminal " & cmdFile
end run
