use AppleScript version "2.4"
use framework "AppKit"
use scripting additions

-- An extra Claude window ("Claude 2", "Claude 3") with its own profile folder + the claude:// link router.
-- install.sh makes one icon per window and puts its profile folder and name here.
set profileName to "__PROFILE__"
set windowName to "__NAME__"
set homeDir to POSIX path of (path to home folder)
set dataDir to homeDir & "Library/Application Support/" & profileName
set routerApp to homeDir & "Applications/Claude Router.app"
set syncScript to (POSIX path of (path to me)) & "Contents/Resources/sync-profile.sh" -- install.sh copies it into the icon

-- the router takes claude:// links and hands them to the right window
do shell script "open -g " & quoted form of routerApp

set pidText to do shell script "pgrep -o -f " & quoted form of ("^/Applications/Claude.app/Contents/MacOS/Claude --user-data-dir=" & dataDir & "$") & " || true"
if pidText is "" then
	-- the window is closed: bring in the main window's sessions, MCP servers and extensions
	set syncOut to do shell script "/bin/zsh " & quoted form of syncScript & " " & quoted form of profileName
	if syncOut contains "same-account " then
		-- the last line is "same-account main" or "same-account Claude 2": the other window on this account
		set t to sameAccountTexts(windowName, text 14 thru -1 of (last paragraph of syncOut))
		display dialog (item 1 of t) buttons {item 2 of t, item 3 of t} default button (item 2 of t) cancel button (item 2 of t) with title windowName with icon caution
	end if
	do shell script "open -n -a Claude --args " & quoted form of ("--user-data-dir=" & dataDir)
else
	set runningApp to current application's NSRunningApplication's runningApplicationWithProcessIdentifier:(pidText as integer)
	if runningApp is not missing value then runningApp's activateWithOptions:(current application's NSApplicationActivateAllWindows)
end if

-- warning {text, cancel button, open button} in the system language: the first of en, ru, de, fr.
-- other: "main" or the name of the other window last signed in to the same account
on sameAccountTexts(windowName, other)
	set isMain to (other is "main")
	repeat with lang in ((current application's NSLocale's preferredLanguages()) as list)
		set lang to lang as text
		if lang starts with "ru" then return {pick(isMain, "В основном окне", "В «" & other & "»") & " и в «" & windowName & "» последним входил один и тот же аккаунт. Если оба окна будут в одном аккаунте, они начнут писать в одни и те же сессии.", "Отмена", "Открыть всё равно"}
		if lang starts with "de" then return {pick(isMain, "Im Hauptfenster", "In „" & other & "“") & " und in „" & windowName & "“ war zuletzt dasselbe Konto angemeldet. Nutzen beide Fenster dasselbe Konto, schreiben sie in dieselben Sitzungen.", "Abbrechen", "Trotzdem öffnen"}
		if lang starts with "fr" then return {pick(isMain, "La fenêtre principale", "« " & other & " »") & " et « " & windowName & " » ont été connectées en dernier au même compte. Si les deux fenêtres utilisent le même compte, elles écriront dans les mêmes sessions.", "Annuler", "Ouvrir quand même"}
		if lang starts with "en" then exit repeat
	end repeat
	return {pick(isMain, "The main window", "“" & other & "”") & " and “" & windowName & "” were last signed in to the same account. If both windows use one account, they will write to the same sessions.", "Cancel", "Open anyway"}
end sameAccountTexts

on pick(condition, a, b)
	if condition then return a
	return b
end pick
