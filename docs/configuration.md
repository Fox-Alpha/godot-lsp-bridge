# Konfiguration — godot-lsp-bridge

## GitHub Copilot CLI (`lsp.json`)

Die Datei `lsp.json` konfiguriert die LSP-Integration für GitHub Copilot CLI.
Es gibt zwei mögliche Ablageorte — beide nutzen dasselbe JSON-Schema:

| Ort | Gültigkeitsbereich |
|---|---|
| `.github/lsp.json` (im Projekt) | Für alle, die am Repository arbeiten (Team-Konfiguration) |
| `~/.copilot/lsp-config.json` (User-Config) | Nur für den eigenen Benutzer, projektübergreifend |

### Minimale Konfiguration

```json
{
  "lspServers": {
    "godot": {
      "command": "godot-lsp-bridge",
      "args": [],
      "fileExtensions": {
        ".gd": "GDScript",
        ".tscn": "GD Scene",
        ".tres": "GD Text Resource"
      },
      "rootUri": "<godot-projektverzeichnis>/"
    }
  }
}
```

**`rootUri`** — Pfad zum Godot-Projektverzeichnis, relativ zur Git-Root.
- Monorepo: `"rootUri": "mein_godot_projekt/"` (Unterverzeichnis)
- Einzelprojekt: `"rootUri": "."` (ganzes Repo ist das Godot-Projekt)

### Mit Debug-Logging

```json
{
  "lspServers": {
    "godot": {
      "command": "godot-lsp-bridge",
      "args": [],
      "env": {
        "GODOT_LSP_BRIDGE_DEBUG": "true"
      },
      "fileExtensions": {
        ".gd": "GDScript",
        ".tscn": "GD Scene",
        ".tres": "GD Text Resource"
      },
      "rootUri": "."
    }
  }
}
```

Das `env`-Feld unterstützt `${VAR}` und `${VAR:-default}` Expansion.

> **Wichtig:** Alle Werte im `env`-Objekt müssen **JSON-Strings** sein, keine Zahlen oder Booleans.
> `"GODOT_LSP_PORT": 6005` (Integer) wird von manchen Clients (u. a. GitHub Copilot CLI)
> beim Laden der Konfiguration stillschweigend verworfen — die Bridge startet dann
> ggf. ganz ohne gesetzte Umgebungsvariable, ohne dass ein Fehler sichtbar wird.
> Richtig: `"GODOT_LSP_PORT": "6005"`.

### Nach Konfigurationsänderungen: `/lsp` Slash-Commands

Copilot CLI lädt `lsp.json`/`lsp-config.json` nicht automatisch neu. Nach jeder
Änderung an der Konfiguration oder nach dem Austausch der Binary in einer
interaktiven Session:

| Befehl | Wirkung |
|---|---|
| `/lsp` bzw. `/lsp show` | Zeigt Status aller konfigurierten LSP-Server |
| `/lsp reload` | Lädt die Konfiguration neu von der Festplatte |
| `/lsp test godot` | Startet testweise eine eigenständige Server-Instanz und prüft die Verbindung |

> **Hinweis:** Nach `/lsp test` bzw. jeder LSP-Nutzung bleibt ggf. ein
> `godot-lsp-bridge`-Prozess aktiv (`ps aux | grep godot-lsp-bridge`). Beim
> Austausch der Binary muss dieser Prozess vorher beendet werden (`kill <PID>`),
> sonst schlägt das Kopieren fehl oder die alte Version bleibt aktiv.

---

## Umgebungsvariablen

| Variable | Standard | Beschreibung |
|---|---|---|
| `GODOT_LSP_HOST` | `127.0.0.1` | Godot LSP Host |
| `GODOT_LSP_PORT` | auto (6005, 6007, 6008) | Port fixieren, wenn auto-discovery nicht funktioniert |
| `GODOT_LSP_BRIDGE_DEBUG` | `false` | Debug-Log aktivieren |
| `GODOT_LSP_BRIDGE_LOG` | `/tmp/godot-lsp-bridge.log` | Log-Dateipfad |

---

## Andere AI Tools

Die Bridge funktioniert mit jedem Tool, das einen LSP-Server per stdio erwartet
(Standard JSON-RPC-Framing mit `Content-Length`-Header). Die Konfiguration ist
tool-spezifisch — typisch wird die Binary als `command` angegeben:

```
command: godot-lsp-bridge
args:    []
```

**Allgemeine Hinweise für die Integration:**

- **Absoluter Pfad oder PATH:** Wenn die Binary nicht im `PATH` liegt (z. B. nach
  `cp ... ~/.local/bin/`, aber `~/.local/bin` fehlt im `PATH`), muss `command` den
  vollen Pfad enthalten, z. B. `/home/user/.local/bin/godot-lsp-bridge`.
- **Godot Editor muss laufen:** Die Bridge selbst startet keinen Godot-Prozess —
  der Editor mit geöffnetem Projekt muss bereits aktiv sein, sonst schlägt der
  initiale Verbindungsaufbau fehl (mit Retry/Reconnect-Logik).
- **`rootUri` beachten:** Manche Clients übergeben `rootUri` relativ zur
  Git-Root, andere relativ zum aktuellen Arbeitsverzeichnis — im Zweifel in der
  Doku des jeweiligen Tools nachsehen.
- **Ein Godot-Editor = eine Bridge-Instanz pro Client-Session:** Godot hält den
  "geöffnet"-Status von Dateien serverseitig über TCP-Reconnects hinweg. Läuft
  parallel ein zweiter Client (z. B. eine IDE mit eigenem LSP-Client) gegen
  denselben Godot-Port, können sich Dokumentzustände gegenseitig beeinflussen.

Weitere Tool-spezifische Setups: bei Interesse im [godot-dev-toolkit Wiki](https://github.com/Fox-Alpha/godot-dev-toolkit/wiki) nachschauen.

---

## Bekannte Ports

Godot verwendet je nach Version und Instanz unterschiedliche Ports:

| Port | Verwendung |
|---|---|
| `6005` | Standard (Godot 4.x, erste Instanz) |
| `6007` | Zweite Godot-Instanz |
| `6008` | Dritte Godot-Instanz |

Die Bridge versucht diese Ports automatisch der Reihe nach.
