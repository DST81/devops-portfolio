# Deployment-Runbook: Bibliotheksverwaltung auf Render

## Zweck und Geltungsbereich

Dieses Dokument beschreibt, wie die Flask-Bibliotheksverwaltung aus dem GitHub-Repository geklont, lokal gestartet, auf Render bereitgestellt und nach dem Deployment überprüft wird.

**Repository:** https://github.com/DST81/devops-portfolio
**Produktionsplattform:** Render
**Anwendung:** Python-/Flask-Webanwendung mit Weboberfläche und REST-API
**Lokaler Endpunkt:** http://127.0.0.1:8000
**Health Check:** `/health`
**Standard-Branch:** `main`

Die Anleitung verwendet den Render-Dashboard-Weg. Sie setzt voraus, dass die zuständige Person Schreibzugriff auf das GitHub-Repository sowie Zugriff auf das Render-Konto hat.

---

## Teil A – Voraussetzungen

### A.1 Benötigte Konten und Berechtigungen

Vor Beginn müssen folgende Voraussetzungen erfüllt sein:

| Voraussetzung | Zweck | Prüfung |
|---|---|---|
| GitHub-Konto | Repository abrufen und Quellcode lesen | Anmeldung unter https://github.com |
| Zugriff auf `DST81/devops-portfolio` | Repository klonen | Repository im Browser öffnen |
| Render-Konto | Webservice erstellen und verwalten | Anmeldung unter https://dashboard.render.com |
| GitHub-Verbindung in Render | Repository für Deployments verbinden | Render-Dashboard → Account Settings bzw. Git Provider |
| Berechtigung zum Erstellen von Services | Webservice anlegen und deployen | Im Render-Konto verfügbare Service-Erstellung prüfen |

Für produktive Änderungen müssen zusätzlich die im Team vereinbarten Freigabe- und Review-Regeln eingehalten werden.

### A.2 Lokal benötigte Werkzeuge

Für die Anleitung werden Git, Python 3.12, pip, Bash und curl benötigt. `make` wird für die Projektbefehle verwendet. Docker mit Compose wird für den zusätzlichen lokalen Containerstart benötigt. Unter Windows Bash-Befehle in WSL oder Git Bash ausführen.

Versionen prüfen:

```bash
git --version
python3 --version
python3 -m pip --version
bash --version
curl --version
make --version
docker --version
docker compose version
```

Soll-Zustand: Git 2.x, Python 3.12.x, pip für Python 3.12, Bash 4 oder neuer, curl und make sind installiert. `docker --version` muss Docker anzeigen; `docker compose version` muss Compose v2 anzeigen. Die Versionsnummern der Werkzeuge werden mit den obigen Befehlen ausgegeben. Docker ist für den lokalen Python-Start nicht erforderlich.

### A.3 Zugriffs- und Sicherheitsregeln

- Änderungen werden über Git und den vorgesehenen Branch veröffentlicht.
- Zugangsdaten, Passwörter und Datenbank-URLs mit Zugangsdaten dürfen nicht in Git eingecheckt werden.
- Geheimnisse werden ausschliesslich über die Environment-Einstellungen von Render beziehungsweise lokale, nicht versionierte `.env`-Dateien bereitgestellt.
- Vor einem Deployment muss bekannt sein, welcher Commit veröffentlicht werden soll.

---

## Teil B – Lokale Installation

### B.1 Repository klonen

Ein Terminal öffnen und die folgenden Befehle ausführen:

```bash
git clone https://github.com/DST81/devops-portfolio.git
cd devops-portfolio
git status
```

Die letzte Ausgabe sollte den aktuellen Branch anzeigen und einen sauberen Arbeitsbaum melden, sofern keine lokalen Änderungen vorliegen.

Die benötigten Dateien kontrollieren:

```bash
ls
```

Unter anderem werden `Dockerfile`, `docker-compose.yml`, `requirements.txt`, `requirements-dev.txt`, `src/app.py`, `src/templates/`, `tests/`, `smoke-test.sh` und `Makefile` erwartet.

### B.2 Virtuelle Python-Umgebung erstellen

```bash
python3 -m venv .venv
```

Aktivierung unter Linux/macOS:

```bash
source .venv/bin/activate
```

Aktivierung unter Windows PowerShell:

```powershell
.\.venv\Scripts\Activate.ps1
```

Danach pip aktualisieren und die Entwicklungsabhängigkeiten installieren:

```bash
python -m pip install --upgrade pip
python -m pip install -r requirements-dev.txt
```

Die Entwicklungsabhängigkeiten umfassen die Laufzeitabhängigkeiten sowie pytest und Ruff.

### B.3 Anwendung starten

Mit aktivierter virtueller Umgebung:

```bash
make run
```

Der Entwicklungsserver startet standardmässig auf Port `8000`. Das Terminal bleibt während des Betriebs geöffnet. Ein anderer Port kann über `PORT` gesetzt werden, zum Beispiel `PORT=8001 make run`.

Erwartet wird eine Meldung des Flask-Entwicklungsservers, dass er unter `http://127.0.0.1:8000` erreichbar ist.

Die Startmeldung kann je nach Betriebssystem und Flask-Version unterschiedlich aussehen.

### B.4 Anwendung prüfen

In einem zweiten Terminal:

```bash
curl -i http://127.0.0.1:8000/health
```

Erwartet werden HTTP `200 OK` und eine JSON-Antwort nach diesem Muster:

```json
{"status":"ok"}
```

Anschliessend die Weboberfläche aufrufen:

http://127.0.0.1:8000

Es sollte die Bibliotheksübersicht erscheinen.

Optional kann die Readiness geprüft werden:

```bash
curl -i http://127.0.0.1:8000/ready
```

Derzeit antwortet `/ready` unabhängig von einer Datenbank mit HTTP `200` und `{"status":"ready"}`. Die Anwendung verwendet In-Memory-Daten.

### B.5 Lokale Tests ausführen

Den Entwicklungsserver gegebenenfalls mit `Ctrl+C` beenden und aus dem Repository-Verzeichnis ausführen:

```bash
make test
```

Die Testsuite wird mit pytest gestartet. Der Befehl muss ohne fehlgeschlagene Tests enden.

Die Anzahl der Tests kann sich ändern. Die optionale Codeprüfung mit Ruff lautet:

```bash
python -m ruff check src tests
```

### B.6 Optional: mit Docker Compose starten

Compose startet den Webservice und PostgreSQL. Die Flask-Anwendung verwendet PostgreSQL derzeit noch nicht; Bücher und Mitglieder bleiben In-Memory-Daten und gehen beim Prozessneustart verloren. Das Datenbank-Volume persistiert nur PostgreSQL-Daten.

Für das lokale DB-Image zuerst ein ignoriertes `.env`-File mit einem zufälligen Passwort erzeugen. Das Passwort wird nicht im Terminal ausgegeben:

```bash
umask 077
python3 -c 'import secrets; print("POSTGRES_PASSWORD=" + secrets.token_hex(24))' > .env
docker compose up --build
```

Erwartet werden ein gesunder Service `db` und ein gestarteter Service `web`. Die App ist unter `http://localhost:8000` erreichbar. Mit `Ctrl+C` stoppen; `docker compose down` entfernt Container, aber erhält das benannte Volume. `.env` ist in `.gitignore` ausgeschlossen und darf nicht committet werden.

---

## Teil C – Konfigurationsvariablen

Die Tabelle erfasst die Umgebungsvariablen, die das Dockerfile, Compose oder die aktuelle App verwenden. Das Setzen von `DATABASE_URL` verbindet die App derzeit **nicht** mit PostgreSQL. Bücher und Mitglieder werden in Prozessspeicher gehalten.

| Name | Standardwert | Geheim? | Wirkung |
|---|---|---|---|
| `PORT` | Lokal `8000`; Docker ohne Vorgabe `10000`; Compose setzt `8000` | Nein | Port, an den Flask/Gunicorn bindet. Render stellt diesen Wert für den Webservice bereit. |
| `GUNICORN_WORKERS` | `1` | Nein | Anzahl Gunicorn-Worker. Bei In-Memory-Daten muss der Wert `1` bleiben, damit Requests denselben Prozessspeicher verwenden. |
| `LOG_LEVEL` | `info` im Docker-Start; Compose setzt `INFO` | Nein | Gunicorn-Log-Level. Die Flask-App nutzt keine eigene Log-Level-Konfiguration. |
| `APP_VERSION` | `0.0.0-dev` | Nein | Docker-Build-Argument, das als Umgebungsvariable ins Image übernommen wird. Die App zeigt oder verwendet es derzeit nicht. |
| `DATABASE_URL` | Nicht gesetzt lokal; Compose baut sie aus DB-Name, Host und Passwort | Ja, wenn sie Zugangsdaten enthält | Compose reicht die URL an `web` weiter. Die App liest sie aktuell nicht; PostgreSQL wird daher nicht als App-Datenspeicher verwendet. |
| `POSTGRES_USER` | `library` | Nein | Benutzername, den das Postgres-Image beim Initialisieren des Compose-Datenbankcontainers anlegt. |
| `POSTGRES_DB` | `library` | Nein | Datenbankname, den das Postgres-Image beim Initialisieren anlegt. |
| `POSTGRES_PASSWORD` | Kein Standard; muss in der ignorierten `.env` gesetzt werden | Ja | Passwort für den lokalen Compose-PostgreSQL-Service und Bestandteil der Compose-`DATABASE_URL`. |
| `PYTHONDONTWRITEBYTECODE` | `1` | Nein | Verhindert das Schreiben von Python-Bytecode-Dateien im Container. |
| `PYTHONUNBUFFERED` | `1` | Nein | Leitet Python-Ausgaben ungepuffert weiter, damit Logs direkt im Container-Log erscheinen. |

### Umgang mit geheimen Werten

**Geheimnisse gehören nicht ins Repository.**

- Lokal: in die nicht versionierte `.env`-Datei im Repository-Root. `.gitignore` schliesst `.env` aus.
- Auf Render: Dashboard → Webservice → Environment. Nur Variablen eintragen, die für diesen Service nötig sind.
- Niemals Zugangsdaten in Git-Commits, Screenshots, öffentlich sichtbare Logs oder Dokumentation schreiben.
- Bei versehentlicher Veröffentlichung ein betroffenes Passwort sofort rotieren und den Vorfall dem Service-Owner melden.

Aktuell ist keine `.env.example`-Datei vorhanden.

---

## Teil D – Deployment auf Render

### D.1 Deployment-Variante

Diese Anleitung verwendet ausschliesslich das Render-Dashboard und verbindet den bestehenden GitHub-Branch `main` direkt mit einem Docker-Webservice.

### D.2 Repository und Webservice verbinden

1. Bei https://dashboard.render.com anmelden.
2. Falls noch nicht geschehen, das GitHub-Konto mit Render verbinden.
3. **New +** auswählen.
4. **Web Service** auswählen.
5. Das Repository `DST81/devops-portfolio` auswählen.
6. Falls das Repository nicht angezeigt wird, die GitHub-Berechtigungen für Render prüfen.
7. Den Branch `main` auswählen.

### D.3 Service konfigurieren

Folgende Einstellungen verwenden:

| Einstellung | Wert |
|---|---|
| Name | `library-app` |
| Runtime / Environment | Docker |
| Branch | `main` |
| Root Directory | Leer lassen |
| Dockerfile Path | `./Dockerfile` |
| Docker Build Context | `.` |
| Instance Type | Free für Labor und Demonstration, sofern verfügbar |
| Anzahl Instanzen | `1` (In-Memory-Daten sind nicht zwischen Instanzen geteilt) |
| Health Check Path | `/health` |

Die Pfade beziehen sich auf das Root-Verzeichnis des verbundenen Repositories. Render baut und startet hier nur den Docker-Webservice. `docker-compose.yml` wird von diesem Render-Service nicht ausgeführt; der Compose-PostgreSQL-Service wird damit nicht auf Render bereitgestellt.

Das Dockerfile bindet Gunicorn an `0.0.0.0:${PORT:-10000}`. Der Build-Kontext `.` ermöglicht den Zugriff auf `src/`, `wsgi.py` und `requirements.txt`.

### D.4 Environment-Variablen eintragen

Im Render-Dashboard unter **Environment** konfigurieren:

| Name | Wert |
|---|---|
| `GUNICORN_WORKERS` | `1` |
| `LOG_LEVEL` | `info` |
| `PORT` | Render stellt den Wert automatisch bereit (Standard `10000`); nicht manuell setzen |

`APP_VERSION` ist optional und hat im Dockerfile einen Build-Standard. `DATABASE_URL` und `POSTGRES_PASSWORD` nicht für diesen Render-Webservice konfigurieren: Die aktuelle App liest `DATABASE_URL` nicht, und Render startet nicht den lokalen Compose-DB-Service. Das Render-Deployment verwendet daher In-Memory-Daten, die bei Neustart oder Redeploy verloren gehen. Die Instanzzahl muss bei `1` bleiben.

### D.5 Ersten Deploy ausführen

1. Die Einstellungen nochmals kontrollieren.
2. Den Service erstellen und den ersten Deploy starten.
3. Den Build- und Deploy-Logs folgen.
4. Warten, bis Render den Deploy als erfolgreich meldet.
5. Die von Render bereitgestellte öffentliche URL öffnen.

Die öffentliche Adresse hat üblicherweise die Form:

```text
https://<service-name>.onrender.com
```

Der tatsächliche Hostname wird von Render vergeben und muss aus dem Dashboard übernommen werden.

Bei Free-Instanzen kann der erste Aufruf nach einer längeren Ruhephase verzögert sein. Dies ist nicht automatisch ein Ausfall.

### D.6 Wiederkehrendes Deployment

Dieser Ablauf gilt, wenn der Render-Service bereits eingerichtet ist und eine neue Version veröffentlicht werden soll.

1. Im Repository die gewünschten Änderungen fertigstellen und lokal testen:

   ```bash
   make test
   python -m ruff check src tests
   ```

2. Änderungen auf einem Feature-Branch committen und pushen:

   ```bash
   git status
   git switch -c feature/<kurze-beschreibung>
   git add <geänderte-dateien>
   git commit -m "Beschreibung der Änderung"
   git push -u origin feature/<kurze-beschreibung>
   ```

   Anschliessend einen Pull Request nach `main` erstellen. Der Render-Service soll den stabilen Branch `main` deployen.

3. Nach dem Merge im Render-Dashboard den Service `library-app` öffnen und den neuen Deploy unter **Events** beziehungsweise **Deploys** verfolgen.

4. Warten, bis Render den Deploy erfolgreich abgeschlossen hat. Bei einem fehlgeschlagenen Deploy die Logs prüfen und nicht ungeprüft weitere Änderungen veröffentlichen.

5. Nach dem Deploy die Prüfungen aus Teil E durchführen: `/health`, Weboberfläche, Smoke-Test und Logs.

6. Commit-SHA, Deploy-Ergebnis und Testergebnisse dokumentieren.

**Erfolgskriterium:** Die neue Version ist aktiv, `/health` liefert HTTP 200, der Smoke-Test endet mit `SMOKE TEST PASSED` und die Logs zeigen keine betriebsverhindernden Fehler.

---

## Teil E – Verifikation nach dem Deploy

Ein erfolgreicher Build allein beweist noch nicht, dass die Anwendung korrekt erreichbar ist. Die folgenden Prüfungen müssen durchgeführt und dokumentiert werden.

### E.1 Health Check

Die tatsächliche Render-URL aus dem Dashboard übernehmen:

```bash
export BASE_URL="https://<service-name>.onrender.com"
curl -i "$BASE_URL/health"
```

Erwartet:

- HTTP-Status `200 OK`
- JSON mit `"status":"ok"`
Erwartet werden HTTP-Status `200` (curl zeigt je nach Verbindung zum Beispiel `HTTP/1.1 200 OK` oder `HTTP/2 200`) und dieser Body:

```json
{"status":"ok"}
```

Die Anwendung liefert derzeit kein Versionsfeld.

### E.2 Weboberfläche

Die URL ohne Pfad im Browser öffnen:

```text
https://<tatsaechliche-service-url>/
```

Erwartet wird die Bibliotheksübersicht und kein Render-Fehlerbildschirm.

### E.3 API-Smoke-Test

Das Smoke-Test-Skript prüft den Ablauf der Bibliotheks-App: Health und Readiness, Mitglied und Buch anlegen, Buch ausleihen, die Ausleihe beim Mitglied prüfen, zurückgeben und die Testdaten löschen. Die Testdaten sind In-Memory und werden vom Skript wieder entfernt.

```bash
bash ./smoke-test.sh "$BASE_URL"
```

Erwartete Abschlussmeldung:

```text
SMOKE TEST PASSED
```

Die IDs sind dynamisch. Entscheidend ist die Abschlussmeldung `SMOKE TEST PASSED`.

Falls die Anwendung während des Tests neu startet oder der Aufruf fehlschlägt, Logs prüfen und den Test nach Behebung der Ursache wiederholen.

### E.4 Logs kontrollieren

1. Im Render-Dashboard den Webservice `library-app` öffnen.
2. **Logs** auswählen.
3. Den Zeitpunkt des letzten Deployments suchen.
4. Prüfen, ob der Flask-Server gestartet ist und HTTP-Anfragen protokolliert werden.
5. Nach Tracebacks, Importfehlern, fehlenden Dateien und wiederholten Neustarts suchen.

Erwartet werden eine Gunicorn-Startmeldung (zum Beispiel `Starting gunicorn`) und erfolgreiche HTTP-Anfragen an `/health`, ohne Tracebacks oder wiederholte Neustarts.

Die Logs dürfen keine Passwörter oder vollständigen Datenbank-URLs mit Zugangsdaten enthalten.

### E.5 Screenshot, URL und Ergebnis dokumentieren

1. Die öffentliche Service-URL im Render-Dashboard kopieren und für die Abgabe notieren. Keine Beispiel-URL als echte URL ausgeben.
2. Die URL im Browser öffnen und `/health` aufrufen, oder im Terminal `curl -i "$BASE_URL/health"` ausführen.
3. Einen Screenshot mit sichtbarer URL und der Antwort `{"status":"ok"}` aufnehmen.
4. Den Screenshot im Repository ablegen, zum Beispiel unter `evidence/render-health.png`, und committen.

Für die Abnahme festhalten:

- Commit-SHA des deployten Codes
- Render-Service-URL
- Zeitpunkt des Deployments
- Ergebnis von `/health`
- Ergebnis des Smoke-Tests
- Ergebnis der Logkontrolle

Ein Deployment gilt erst als verifiziert, wenn Health Check, Oberfläche, Smoke-Test und Logs geprüft wurden.

---

## Teil F – Rollback

### F.1 Wann ist ein Rollback erforderlich?

Ein Rollback ist angebracht, wenn ein neuer Deploy die Anwendung beeinträchtigt, beispielsweise durch einen fehlgeschlagenen Start, fehlerhafte API-Antworten oder einen wiederholt fehlschlagenden Health Check.

Vor dem Rollback den fehlerhaften Deploy und die zugehörigen Logs dokumentieren.

### F.2 Auf eine frühere Version zurückkehren

1. Render-Dashboard öffnen.
2. Den Service `library-app` auswählen.
3. **Deploys** beziehungsweise **Events** öffnen; die genaue Bezeichnung kann sich in der Render-Oberfläche ändern.
4. Den letzten nachweislich funktionierenden Deploy anhand von Zeitstempel und Commit-SHA identifizieren.
5. Über die verfügbare Rollback-Funktion auf diesen Deploy zurückkehren.
6. Die Bestätigung abwarten und kontrollieren, dass die frühere Version wieder aktiv ist.

Falls Render für den betreffenden Deploy keine Rollback-Aktion anbietet: **Manual Deploy** öffnen, **Deploy a specific commit** auswählen und die SHA des letzten funktionierenden Commits aus GitHub eintragen. Danach auf den erfolgreichen Abschluss des Deploys warten.

Nicht blind den neuesten Deploy erneut starten: Das würde den fehlerhaften Code möglicherweise wieder ausrollen.

### F.3 Rollback verifizieren

Nach dem Rollback dieselben Prüfungen wie in Teil E durchführen:

```bash
curl -i "$BASE_URL/health"
```

Erwartet werden HTTP `200 OK` und `{"status":"ok"}`.

Anschliessend:

- Weboberfläche öffnen
- Smoke-Test ausführen
- Render-Logs auf Startfehler prüfen
- Commit-SHA des aktiven Deployments dokumentieren

### F.4 Grenzen des Rollbacks

Ein Rollback der Anwendung setzt nicht automatisch Datenbankinhalte auf einen früheren Zustand zurück.

Die aktuelle Anwendung hält Bücher und Mitglieder ausschliesslich im Arbeitsspeicher. Deshalb gehen diese Daten bei einem Neustart oder Redeploy verloren. Falls später eine persistente Datenbank ergänzt wird, gilt zusätzlich:

- Änderungen an persistenten Daten bleiben möglicherweise bestehen.
- Datenbankmigrationen können mit älteren Anwendungsversionen inkompatibel sein.
- Ein Rollback ersetzt keine Datenbanksicherung.

Bei produktiven Datenbankänderungen muss vorab ein separates Backup- und Wiederherstellungsverfahren existieren. Bei Datenverlust oder inkompatiblen Migrationen den Service-Owner und Datenbankverantwortlichen hinzuziehen.

---

## Teil G – Troubleshooting

### Fehler 1: Render findet das Root Directory nicht

**Symptom**

Der Deploy bricht mit einer Meldung ähnlich dieser ab:

```text
lstat /opt/render/project/src/beispiel-app:
no such file or directory
```

**Ursache**

In der Render-Konfiguration wurde ein Root Directory `beispiel-app` angegeben, das am erwarteten Ort nicht existiert.

**Lösung**

- Root Directory im Dashboard leeren.
- Dockerfile Path auf `./Dockerfile` setzen.
- Docker Build Context auf `.` setzen.
- Prüfen, dass `Dockerfile`, `docker-compose.yml`, `requirements.txt` und `src/app.py` im Repository-Root beziehungsweise unter `src/` liegen.
- Erneut deployen.

### Fehler 2: Render meldet einen fehlgeschlagenen Health Check

**Symptom**

Der Container wird gebaut, der Deploy wird aber nicht als erfolgreich aktiviert.

**Ursache**

Der Health Check ist auf einen nicht vorhandenen Pfad gesetzt, zum Beispiel `/metrics`. Die Anwendung stellt `/health` bereit. `/ready` liefert aktuell ebenfalls HTTP 200, prüft aber weder Datenbank noch weitere Abhängigkeiten.

**Lösung**

- Health Check Path auf `/health` setzen.
- Prüfen, ob der Flask-Server erfolgreich startet.
- Portkonfiguration kontrollieren.
- Den Endpunkt direkt über die öffentliche Service-URL testen.

### Fehler 3: Anwendung ist nach längerer Inaktivität scheinbar ausgefallen

**Symptom**

Der erste Aufruf dauert ungewöhnlich lange oder läuft in einen Timeout. Spätere Aufrufe funktionieren wieder.

**Ursache**

Eine Free-Instanz kann nach einer Ruhephase heruntergefahren werden und muss bei einer neuen Anfrage erst wieder starten.

**Lösung**

- Einen erneuten Aufruf durchführen und ausreichend auf den Start warten.
- Render-Logs auf den Neustart prüfen.
- `/health` erneut aufrufen.
- Bei dauerhaftem Ausfall nicht von einem Cold Start ausgehen, sondern Startfehler und Logs untersuchen.

### Fehler 4: Bücher oder Mitglieder fehlen nach einem Neustart

**Symptom**

Ein Buch oder Mitglied wurde angelegt, ist nach einem Container-Neustart oder Redeploy aber nicht mehr vorhanden.

**Ursache**

Die Anwendung speichert Bücher und Mitglieder in Python-Listen im Arbeitsspeicher. Diese Daten werden nicht in PostgreSQL geschrieben und gehen beim Neustart des Prozesses verloren. `DATABASE_URL` wird aktuell nicht ausgewertet.

**Lösung**

- Für den aktuellen Lernstand ist der Datenverlust beim Neustart erwartetes Verhalten.
- Für persistente Daten müssen zuerst Datenbankmodelle und Datenbankzugriffe in der App implementiert werden; das Setzen von `DATABASE_URL` allein reicht nicht.
- Nach der Änderung den Smoke-Test erneut ausführen.

### Fehler 5: Anwendung startet nicht wegen eines falschen Ports

**Symptom**

Der Container läuft scheinbar, aber Render kann die Anwendung nicht erreichen oder meldet einen fehlgeschlagenen Health Check.

**Ursache**

Der Container muss auf dem von Render vorgegebenen `PORT` lauschen. Das Dockerfile verwendet `PORT` und fällt lokal auf `10000` zurück; Compose setzt `PORT=8000`.

**Lösung**

- Prüfen, dass `PORT` im Render-Service `10000` entspricht beziehungsweise von Render bereitgestellt wird.
- `GUNICORN_WORKERS=1` setzen und den Deploy neu starten.
- Neu deployen und `/health` testen.

### Fehler 6: Ein zuvor angelegtes Buch oder Mitglied antwortet mit 404

**Symptom**

Ein Buch oder Mitglied wird angelegt, aber bei einem späteren Aufruf der ID kommt `404` oder der Datensatz fehlt nach einem Neustart.

**Ursache**

Die App speichert Datensätze im Prozessspeicher. Ein Neustart leert diesen Speicher. Mehr als ein Gunicorn-Worker hätte ausserdem voneinander getrennte Listen; deshalb muss `GUNICORN_WORKERS=1` bleiben.

**Lösung**

- `GUNICORN_WORKERS` auf `1` setzen.
- Nach einem Neustart Datensätze neu anlegen.
- Für persistente Daten muss die App später tatsächlich an PostgreSQL angebunden werden; `DATABASE_URL` allein aktiviert das nicht.

### Fehler 7: Geheimnis erscheint in einem Log oder Commit

**Symptom**

Eine Datenbank-URL oder ein Passwort ist in Logs, einem Screenshot oder einem Git-Commit sichtbar.

**Ursache**

Ein vertraulicher Wert wurde protokolliert oder versehentlich versioniert.

**Lösung**

- Betroffene Zugangsdaten sofort als kompromittiert behandeln.
- Passwort beziehungsweise Zugangsdaten beim jeweiligen Anbieter rotieren.
- Logs und Repository auf weitere Offenlegung prüfen.
- `.env` aus dem Repository entfernen und sicherstellen, dass sie in `.gitignore` steht.
- Den Vorfall an den Service-Owner melden.

Das Löschen eines Git-Commits allein macht ein bereits veröffentlichtes Geheimnis nicht wieder sicher.

---

## Teil H – Kontakt und Eskalation

### Zuständigkeiten

| Rolle | Zuständigkeit | Kontakt |
|---|---|---|
| Service-Owner | Gesamtverantwortung, Deployment-Freigabe und Rollback-Entscheidung | `<Name oder Team>` |
| Betriebsverantwortliche Person | Render-Service, Logs, Health Checks und Erstdiagnose | `<Name oder Team>` |
| Repository-Verantwortliche Person | Quellcode, Dockerfile, Branches und GitHub-Berechtigungen | `<Name oder Team>` |
| Datenbankverantwortliche Person | PostgreSQL, Zugangsdaten, Backups und Wiederherstellung | `<Name oder Team>` |
| Eskalationsstelle | Übernahme bei ungelösten oder schwerwiegenden Störungen | `<Name oder Team>` |

### Kommunikationsweg

1. Fehlerbild, Zeitpunkt, Service-URL und Commit-SHA dokumentieren.
2. Relevante Logs und Ergebnisse der Health- und Smoke-Tests sichern.
3. Den Betriebsverantwortlichen über `<Team-Chat / Ticketsystem / E-Mail>` informieren.
4. Wenn nach **30 Minuten** keine Lösung gefunden wurde, an `<Eskalationsstelle>` eskalieren.
5. Bei Sicherheitsvorfällen, vermutetem Datenverlust oder offen gelegten Geheimnissen sofort eskalieren und nicht erst 30 Minuten warten.

Keine Passwörter, Tokens oder vollständigen Datenbank-URLs in Tickets oder Team-Chats veröffentlichen.
