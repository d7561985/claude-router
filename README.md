# Claude Router

English · [Русский](README.ru.md) · [Deutsch](README.de.md) · [Français](README.fr.md)

Run up to three windows of the Claude desktop app for macOS side by side, each signed in to its own
account. Google and SSO sign-in work in all of them, and sessions, skills, plugins and MCP servers are
shared.

> Unofficial tool. It relies on how the Claude app works today (the `--user-data-dir` flag, profile
> folders, `claude://` links); an app update may change that.

## Install

Requires macOS 13+, the Claude app in `/Applications` and the Command Line Tools
(`xcode-select --install`).

```bash
git clone https://github.com/d7561985/claude-router.git ~/projects/claude-router
```

```bash
~/projects/claude-router/install.sh
```

This creates `~/Applications/Claude Router.app` and the `Claude 2.app` and `Claude 3.app` icons in
`~/Applications` (Claude's icon with the window number) and puts the icons in the Dock right after
Claude. A second Claude icon kept in the Dock opens the main window, so the installer removes it.
Run `install.sh` again to update everything; icons you moved in the Dock stay where they are.

## Usage

1. The main window is the regular Claude app.
2. The second and third windows are the "Claude 2" and "Claude 3" icons. Each starts the router,
   brings the main window's sessions, MCP servers and extensions into its window's profile, and opens
   its window; if the window is already open, the icon brings it to the front.
3. When several windows are open and a `claude://` link arrives (for example, the reply of a Google or
   SSO sign-in), the router asks which window should open it. When signing in to "Claude 2" or
   "Claude 3", choose that window.

One rule: **one account in one window at a time.** The app has no protection against two windows
working on the same session. If the window you are opening and another one were last signed in to
the same account, the icon warns you.

After a restart nothing needs to be started by hand: the "Claude 2" and "Claude 3" icons start the
router themselves.
While only the main window is open, Claude handles `claude://` links on its own.

The router's chooser and the icon's warning use the first of English, Russian, German and French in
your macOS language list (System Settings → General → Language & Region); otherwise English.

Check which app receives the links and which windows are open:

```bash
"$HOME/Applications/Claude Router.app/Contents/MacOS/Claude Router" --status
```

Router log: `~/Library/Logs/Claude Router/router.log` (link parameters are not logged: sign-in replies
carry codes there).

## How it works

**Extra windows.** `open -n -a Claude --args --user-data-dir=…/Claude-2` (`Claude-3` for the third)
starts the app with its own profile folder: its own sign-in and cookies. The app's single-instance
lock is per profile folder, so the windows do not interfere with each other.

**Sign-in.** The app runs Google and SSO sign-in in the browser and gets the reply back as a
`claude://` link. To macOS all the windows are the same app, so the link goes to the main window and
the others never sign in (the main window's log says
`Google sign-in code does not answer a sign-in this app started; ignoring`). The router is the
`claude://` handler: with several windows open it asks where to send the link and hands it to the chosen
process as an "open URL" event (GURL) addressed by its pid. While Claude is not the handler, the app's
own code may sign in through Apple's sign-in sheet, which returns the reply straight to its window.
Claude makes itself the `claude://` handler again every time it starts, so the router takes it back
every 5 seconds.

**What the windows share:**

- Automatically — `~/.claude` (the app doesn't change this folder): CLAUDE.md, skills,
  `settings.json`, Claude Code plugins, MCP servers from `~/.claude.json` and project `.mcp.json`
  files, memory, conversation files.
- Through `sync-profile.sh` (each icon keeps its own copy), before each start of "Claude 2" or
  "Claude 3": the session list is a link to the main
  window's folder (sessions are stored per account, so each window sees the sessions of its own
  account), the extension folders are links; the app's MCP servers (`mcpServers`), MCP tool toggles
  and the extension list are copies. Copies, not links: the app writes some files through a temporary
  file and a rename, so a link to a file would turn into a copy after the first write. The source is
  the main window: add MCP servers there.
- Can't be linked — what an account keeps on the server: connectors (Gmail, Drive, Calendar),
  plugins enabled on the account, claude.ai chats.

## If an extra window offers a different sign-in

A profile can switch to third-party provider mode: sign-in with an Anthropic Console token, no
regular claude.ai sign-in, logs written to `~/Library/Logs/Claude-3p/`. The sign is
`"deploymentMode": "3p"` in `~/Library/Application Support/Claude-2-3p/claude_desktop_config.json`
(`Claude-3-3p` for the third window). Close that window, set it to `"1p"` there and open the window
again with its icon in the Dock.

## Uninstall

```bash
pkill -x "Claude Router"; rm -rf "$HOME/Applications/Claude Router.app" "$HOME/Applications/Claude 2.app" "$HOME/Applications/Claude 3.app"
```

Drag the "Claude 2" and "Claude 3" icons out of the Dock. Claude becomes the `claude://` handler
again the next time it starts. The profile folders stay in `~/Library/Application Support/Claude-2`
and `Claude-3`; their link to the main window's sessions is `claude-code-sessions` (removing the link
doesn't touch the sessions).

## Files

| File | What it does |
|---|---|
| `main.swift`, `Info.plist`, `build.sh` | the router, `~/Applications/Claude Router.app` |
| `launcher.applescript` | the "Claude 2" and "Claude 3" icons |
| `badge-icon.swift` | the icons' picture: Claude's icon with the window number |
| `sync-profile.sh` | brings the main window's sessions, MCP servers and extensions into an extra window |
| `install.sh` | builds and installs all of the above, puts the icons in the Dock |

Testing the chooser without the dialog: `defaults write local.claude.router testPick "Claude 2"` —
the next link goes to "Claude 2", then the setting resets.

## License

MIT
