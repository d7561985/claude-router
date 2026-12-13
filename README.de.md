# Claude Router

[English](README.md) · [Русский](README.ru.md) · Deutsch · [Français](README.fr.md)

Bis zu drei Fenster der Claude-Desktop-App für macOS nebeneinander, jedes mit einem eigenen Konto.
Die Anmeldung über Google und SSO funktioniert in allen, Sitzungen, Skills, Plugins und MCP-Server
sind gemeinsam.

> Inoffizielles Werkzeug. Es stützt sich darauf, wie die Claude-App heute funktioniert (das Flag
> `--user-data-dir`, Profilordner, `claude://`-Links); ein Update der App kann das ändern.

## Installation

Voraussetzungen: macOS 13+, die Claude-App in `/Applications` und die Command Line Tools
(`xcode-select --install`).

```bash
git clone https://github.com/d7561985/claude-router.git ~/projects/claude-router
```

```bash
~/projects/claude-router/install.sh
```

Danach gibt es `~/Applications/Claude Router.app` und die Symbole `Claude 2.app` und `Claude 3.app`
in `~/Applications` (das Claude-Symbol mit der Fensternummer); die Symbole stehen im Dock direkt
hinter Claude. Ein zweites im Dock behaltenes Claude-Symbol öffnet das Hauptfenster, deshalb entfernt
die Installation es. Ein erneuter Aufruf von `install.sh` aktualisiert alles; Symbole, die Sie im
Dock verschoben haben, bleiben an ihrem Platz.

## Verwendung

1. Das Hauptfenster ist die normale Claude-App.
2. Das zweite und dritte Fenster sind die Symbole „Claude 2“ und „Claude 3“. Jedes startet den
   Router, übernimmt Sitzungen, MCP-Server und Erweiterungen des Hauptfensters in das Profil seines
   Fensters und öffnet es; ist das Fenster schon offen, holt das Symbol es nach vorn.
3. Sind mehrere Fenster offen und trifft ein `claude://`-Link ein (zum Beispiel die Antwort einer
   Anmeldung über Google oder SSO), fragt der Router, welches Fenster ihn öffnen soll. Bei der
   Anmeldung in „Claude 2“ oder „Claude 3“ wählen Sie dieses Fenster.

Eine Regel: **ein Konto in nur einem Fenster zur selben Zeit.** Die App schützt nicht davor, dass zwei
Fenster an derselben Sitzung arbeiten. Waren das Fenster, das Sie öffnen, und ein anderes zuletzt mit
demselben Konto angemeldet, warnt das Symbol.

Nach einem Neustart muss nichts von Hand gestartet werden: Die Symbole „Claude 2“ und „Claude 3“
starten den Router selbst. Solange nur das Hauptfenster offen ist, verarbeitet Claude `claude://`-Links selbst.

Das Auswahlfenster des Routers und die Warnung des Symbols erscheinen in der ersten Sprache aus
Englisch, Russisch, Deutsch und Französisch in Ihrer Sprachliste von macOS (Systemeinstellungen →
Allgemein → Sprache & Region); sonst auf Englisch.

Prüfen, welche App die Links empfängt und welche Fenster offen sind:

```bash
"$HOME/Applications/Claude Router.app/Contents/MacOS/Claude Router" --status
```

Protokoll des Routers: `~/Library/Logs/Claude Router/router.log` (Link-Parameter werden nicht
protokolliert: In Anmeldeantworten stehen dort Codes).

## Wie es funktioniert

**Zusätzliche Fenster.** `open -n -a Claude --args --user-data-dir=…/Claude-2` (für das dritte
`Claude-3`) startet die App mit einem eigenen Profilordner: eigene Anmeldung, eigene Cookies. Die
Sperre „nur eine Instanz“ setzt die App pro Profilordner, deshalb stören sich die Fenster nicht.

**Anmeldung.** Die Anmeldung über Google und SSO führt die App im Browser durch, die Antwort kommt als
`claude://`-Link zurück. Für macOS sind alle Fenster dieselbe App, deshalb erhält das Hauptfenster den
Link, und die anderen melden sich nie an (im Protokoll des Hauptfensters steht
`Google sign-in code does not answer a sign-in this app started; ignoring`). Der Router ist der
Handler für `claude://`: Bei mehreren offenen Fenstern fragt er, wohin, und übergibt den Link dem
gewählten Prozess als Ereignis „URL öffnen“ (GURL) an dessen PID. Solange Claude nicht der Handler
ist, kann sich die App laut ihrem eigenen Code über das Anmeldefenster von Apple anmelden, das die
Antwort direkt an ihr Fenster zurückgibt. Claude macht sich bei jedem Start wieder zum Handler für
`claude://` — der Router holt ihn sich alle 5 Sekunden zurück.

**Was die Fenster teilen:**

- Von selbst — `~/.claude` (die App ändert diesen Ordner nicht): CLAUDE.md, Skills, `settings.json`,
  Plugins von Claude Code, MCP-Server aus `~/.claude.json` und den `.mcp.json` der Projekte, Memory,
  Gesprächsdateien.
- Über `sync-profile.sh` (jedes Symbol hat eine eigene Kopie) vor jedem Start von „Claude 2“ oder
  „Claude 3“: Die Sitzungsliste ist ein Link auf den Ordner
  des Hauptfensters (Sitzungen liegen pro Konto, daher sieht jedes Fenster die Sitzungen seines
  Kontos), die Ordner der Erweiterungen sind Links; die MCP-Server der App (`mcpServers`), die
  Schalter der MCP-Werkzeuge und die Liste der Erweiterungen sind Kopien. Kopien statt Links: Die App
  schreibt einen Teil der Dateien über eine temporäre Datei und Umbenennen, ein Link auf eine Datei
  würde nach dem ersten Schreiben zur Kopie. Quelle ist das Hauptfenster: MCP-Server dort hinzufügen.
- Nicht verknüpfbar — was ein Konto auf dem Server speichert: Connectors (Gmail, Drive, Calendar), auf
  dem Konto aktivierte Plugins, Chats auf claude.ai.

## Wenn ein zusätzliches Fenster eine andere Anmeldung anbietet

Ein Profil kann in den Modus eines Drittanbieters wechseln: Anmeldung mit einem Token der Anthropic
Console, keine normale Anmeldung bei claude.ai, Protokolle in `~/Library/Logs/Claude-3p/`.
Erkennungszeichen: `"deploymentMode": "3p"` in
`~/Library/Application Support/Claude-2-3p/claude_desktop_config.json` (für das dritte Fenster
`Claude-3-3p`). Schließen Sie dieses Fenster, setzen Sie dort `"1p"` und öffnen Sie das Fenster wieder
über sein Symbol im Dock.

## Deinstallieren

```bash
pkill -x "Claude Router"; rm -rf "$HOME/Applications/Claude Router.app" "$HOME/Applications/Claude 2.app" "$HOME/Applications/Claude 3.app"
```

Ziehen Sie die Symbole „Claude 2“ und „Claude 3“ aus dem Dock. Beim nächsten Start wird Claude wieder
zum Handler für `claude://`. Die Profilordner bleiben in `~/Library/Application Support/Claude-2` und
`Claude-3`; ihr Link auf die Sitzungen des Hauptfensters ist `claude-code-sessions` (das Löschen des
Links lässt die Sitzungen unberührt).

## Dateien

| Datei | Was sie tut |
|---|---|
| `main.swift`, `Info.plist`, `build.sh` | der Router, `~/Applications/Claude Router.app` |
| `launcher.applescript` | die Symbole „Claude 2“ und „Claude 3“ |
| `badge-icon.swift` | das Bild der Symbole: das Claude-Symbol mit der Fensternummer |
| `sync-profile.sh` | übernimmt Sitzungen, MCP-Server und Erweiterungen des Hauptfensters in ein zusätzliches |
| `install.sh` | baut und installiert all das, legt die Symbole ins Dock |

Das Auswahlfenster ohne Dialog testen: `defaults write local.claude.router testPick "Claude 2"` — der
nächste Link geht an „Claude 2“, danach wird die Einstellung zurückgesetzt.

## Lizenz

MIT
