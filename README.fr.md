# Claude Router

[English](README.md) · [Русский](README.ru.md) · [Deutsch](README.de.md) · Français

Jusqu'à trois fenêtres de l'application de bureau Claude pour macOS côte à côte, chacune connectée à
son propre compte. La connexion via Google et SSO fonctionne dans toutes, et les sessions, skills,
plugins et serveurs MCP sont partagés.

> Outil non officiel. Il repose sur le fonctionnement actuel de l'application Claude (l'option
> `--user-data-dir`, les dossiers de profil, les liens `claude://`) ; une mise à jour de l'application
> peut changer cela.

## Installation

Il faut macOS 13+, l'application Claude dans `/Applications` et les Command Line Tools
(`xcode-select --install`).

```bash
git clone https://github.com/d7561985/claude-router.git ~/projects/claude-router
```

```bash
~/projects/claude-router/install.sh
```

Cela crée `~/Applications/Claude Router.app` et les icônes `Claude 2.app` et `Claude 3.app` dans
`~/Applications` (l'icône de Claude avec le numéro de la fenêtre), et place les icônes dans le Dock
juste après Claude. Une deuxième icône Claude gardée dans le Dock ouvre la fenêtre principale :
l'installation la retire. Relancer `install.sh` met tout à jour ; les icônes que vous avez déplacées
dans le Dock restent à leur place.

## Utilisation

1. La fenêtre principale est l'application Claude habituelle.
2. Les deuxième et troisième fenêtres, ce sont les icônes « Claude 2 » et « Claude 3 ». Chacune
   lance le routeur, reprend dans le profil de sa fenêtre les sessions, serveurs MCP et extensions de
   la fenêtre principale, puis ouvre sa fenêtre ; si la fenêtre est déjà ouverte, l'icône la met au
   premier plan.
3. Quand plusieurs fenêtres sont ouvertes et qu'un lien `claude://` arrive (par exemple la réponse
   d'une connexion via Google ou SSO), le routeur demande quelle fenêtre doit l'ouvrir. Pour vous
   connecter dans « Claude 2 » ou « Claude 3 », choisissez cette fenêtre.

Une seule règle : **un compte dans une seule fenêtre à la fois.** L'application n'empêche pas deux
fenêtres de travailler sur la même session. Si la fenêtre que vous ouvrez et une autre ont été
connectées en dernier au même compte, l'icône vous prévient.

Après un redémarrage, rien à lancer à la main : les icônes « Claude 2 » et « Claude 3 » lancent le
routeur elles-mêmes. Tant
que seule la fenêtre principale est ouverte, Claude traite lui-même les liens `claude://`.

La fenêtre de choix du routeur et l'avertissement de l'icône s'affichent dans la première langue,
parmi l'anglais, le russe, l'allemand et le français, de votre liste de langues macOS (Réglages
Système → Général → Langue et région) ; sinon en anglais.

Vérifier quelle application reçoit les liens et quelles fenêtres sont ouvertes :

```bash
"$HOME/Applications/Claude Router.app/Contents/MacOS/Claude Router" --status
```

Journal du routeur : `~/Library/Logs/Claude Router/router.log` (les paramètres des liens n'y sont pas
écrits : les réponses de connexion contiennent des codes).

## Comment ça marche

**Fenêtres supplémentaires.** `open -n -a Claude --args --user-data-dir=…/Claude-2` (`Claude-3` pour
la troisième) lance l'application avec son propre dossier de profil : sa propre connexion et ses
propres cookies. Le verrou « une seule instance » de l'application porte sur le dossier de profil,
donc les fenêtres ne se gênent pas.

**Connexion.** L'application mène la connexion Google et SSO dans le navigateur et reçoit la réponse
sous forme de lien `claude://`. Pour macOS, toutes les fenêtres sont la même application : le lien part
donc vers la fenêtre principale et les autres ne se connectent jamais (le journal de la fenêtre
principale indique `Google sign-in code does not answer a sign-in this app started; ignoring`). Le
routeur est le gestionnaire de `claude://` : avec plusieurs fenêtres ouvertes, il demande où envoyer le
lien et le transmet au processus choisi sous forme d'événement « ouvrir l'URL » (GURL) adressé à son
pid. Tant que Claude n'est pas le gestionnaire, son propre code peut passer par la feuille de
connexion d'Apple, qui renvoie la réponse directement dans sa fenêtre. Claude se redéclare
gestionnaire de `claude://` à chaque démarrage ; le routeur reprend la main toutes les 5 secondes.

**Ce que les fenêtres partagent :**

- D'office — `~/.claude` (l'application ne modifie pas ce dossier) : CLAUDE.md, skills,
  `settings.json`, plugins de Claude Code, serveurs MCP de `~/.claude.json` et des `.mcp.json` des
  projets, mémoire, fichiers de conversation.
- Via `sync-profile.sh` (chaque icône en garde sa propre copie), avant chaque lancement de
  « Claude 2 » ou « Claude 3 » : la liste des sessions est un lien
  vers le dossier de la fenêtre principale (les sessions sont rangées par compte, chaque fenêtre voit
  donc celles de son compte), les dossiers d'extensions sont des liens ; les serveurs MCP de
  l'application (`mcpServers`), les interrupteurs des outils MCP et la liste des extensions sont des
  copies. Des copies et non des liens : l'application écrit certains fichiers via un fichier
  temporaire puis un renommage, et un lien vers un fichier deviendrait une copie après la première
  écriture. La source est la fenêtre principale : ajoutez-y les serveurs MCP.
- Impossible à lier — ce que le compte garde sur le serveur : connecteurs (Gmail, Drive, Calendar),
  plugins activés sur le compte, conversations claude.ai.

## Si une fenêtre supplémentaire propose une autre connexion

Un profil peut passer en mode fournisseur tiers : connexion avec un jeton Anthropic Console, pas de
connexion claude.ai habituelle, journaux écrits dans `~/Library/Logs/Claude-3p/`. Le signe :
`"deploymentMode": "3p"` dans `~/Library/Application Support/Claude-2-3p/claude_desktop_config.json`
(`Claude-3-3p` pour la troisième fenêtre). Fermez cette fenêtre, mettez-y `"1p"` et rouvrez la
fenêtre avec son icône dans le Dock.

## Désinstallation

```bash
pkill -x "Claude Router"; rm -rf "$HOME/Applications/Claude Router.app" "$HOME/Applications/Claude 2.app" "$HOME/Applications/Claude 3.app"
```

Faites glisser les icônes « Claude 2 » et « Claude 3 » hors du Dock. Claude redevient le gestionnaire
de `claude://` à son prochain démarrage. Les dossiers de profil restent dans
`~/Library/Application Support/Claude-2` et `Claude-3` ; leur lien vers les sessions de la fenêtre
principale est `claude-code-sessions` (supprimer le lien ne touche pas aux sessions).

## Fichiers

| Fichier | Rôle |
|---|---|
| `main.swift`, `Info.plist`, `build.sh` | le routeur, `~/Applications/Claude Router.app` |
| `launcher.applescript` | les icônes « Claude 2 » et « Claude 3 » |
| `badge-icon.swift` | l'image des icônes : l'icône de Claude avec le numéro de la fenêtre |
| `sync-profile.sh` | reprend dans une fenêtre supplémentaire les sessions, serveurs MCP et extensions de la fenêtre principale |
| `install.sh` | compile et installe le tout, place les icônes dans le Dock |

Tester la fenêtre de choix sans boîte de dialogue : `defaults write local.claude.router testPick "Claude 2"`
— le lien suivant part vers « Claude 2 », puis le réglage est effacé.

## Licence

MIT
