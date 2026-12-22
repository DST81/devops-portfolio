# MONITORING.md – Library

Autor/in: `Daniela Studer` · Datum: `22. Dezember 2026` · App-Version (`library_info`): `1.0.0`

## 1 – Dashboard-Dokumentation

Das Grafana-Dashboard **Library Overview** überwacht die HTTP-Anfragen, Serverfehler, Antwortzeiten und die Version der Library-Anwendung.

### Panel: Request-Rate (req/s)

| Feld | Inhalt |
| --- | --- |
| Metrik | `flask_http_request_total` |
| PromQL | `sum(rate(flask_http_request_total[5m]))` |
| Frage | Wie viele HTTP-Anfragen verarbeitet die Library-Anwendung pro Sekunde? |
| Normalbereich | Bei geringer oder keiner Nutzung nahe 0 req/s; bei Testlast abhängig von der Anzahl der Anfragen. |
| Eingriffsschwelle | Bei unerwartet starkem Anstieg die Ursache und die Anwendungslogs prüfen. |

### Panel: Fehlerrate 5xx (Anteil)

| Feld | Inhalt |
| --- | --- |
| Metrik | `flask_http_request_total` |
| PromQL | `(sum(rate(flask_http_request_total{status=~"5.."}[5m])) / sum(rate(flask_http_request_total[5m]))) or vector(0)` |
| Frage | Welcher Anteil der HTTP-Anfragen endet mit einem Serverfehler (HTTP 5xx)? |
| Normalbereich | 0 % bei fehlerfreiem Betrieb. |
| Eingriffsschwelle | Über 5 % über mehrere Minuten: Anwendungslogs und letzte Änderungen prüfen. |

### Panel: p95-Latenz (s)

| Feld | Inhalt |
| --- | --- |
| Metrik | `flask_http_request_duration_seconds_bucket` |
| PromQL | `histogram_quantile(0.95, sum by (le) (rate(flask_http_request_duration_seconds_bucket[5m])))` |
| Frage | Wie lange dauern 95 % der HTTP-Anfragen höchstens? |
| Normalbereich | Bei normalen CRUD-Anfragen möglichst unter 0,5 Sekunden. |
| Eingriffsschwelle | Über 1 Sekunde über mehrere Minuten: langsame Endpunkte und Ressourcenverbrauch untersuchen. |

### Panel: Version (library_info)

| Feld | Inhalt |
| --- | --- |
| Metrik | `library_info` |
| PromQL | `library_info` |
| Frage | Welche Version der Library-Anwendung läuft aktuell? |
| Normalbereich | `library_info{version="1.0.0"} 1` |
| Eingriffsschwelle | Bei einer unerwarteten Version Deployment und Image-Tag überprüfen. |

### Panel: p99 Latency by Endpoint

| Feld | Inhalt |
| --- | --- |
| Metrik | `flask_http_request_duration_seconds_bucket` |
| PromQL | `histogram_quantile(0.99, sum by (le, path) (rate(flask_http_request_duration_seconds_bucket[5m])))` |
| Frage | Welche Endpunkte haben besonders lange Antwortzeiten im langsamsten 1 % der Anfragen? |
| Normalbereich | Die p99-Latenz sollte möglichst unter 1 Sekunde liegen. |
| Eingriffsschwelle | Bei einem Endpunkt über 2 Sekunden: betroffenen API-Endpunkt und dessen Verarbeitung untersuchen. |


## 2 – SLOs mit Error Budget

### SLO 1 – Erfolgreiche HTTP-Anfragen

- **SLI:** Anteil der erfolgreichen HTTP-Anfragen. Als erfolgreich gelten alle Anfragen ohne HTTP-Serverfehler (Statuscode 5xx). Gemessen wird mit der Metrik `flask_http_request_total`.
- **SLI-Abfrage (PromQL):**

  ```promql
  1 -
  (
    sum(increase(flask_http_request_total{status=~"5.."}[30d]))
    /
    clamp_min(sum(increase(flask_http_request_total[30d])),1)
  )
  ```

- **SLO:** Mindestens 99,5 % aller HTTP-Anfragen sollen innerhalb eines Zeitraums von 30 Tagen erfolgreich sein.
- **Error Budget:** 0,5 % der gesamten HTTP-Anfragen dürfen mit einem Serverfehler (5xx) enden.

  Beispiel bei 10'000 Anfragen:
  - Erlaubte fehlerhafte Anfragen: 10'000 × 0,005 = 50.
  - Es dürfen somit höchstens 50 Anfragen innerhalb von 30 Tagen einen 5xx-Fehler zurückgeben.

- **Begründung:** Eine Verfügbarkeit von 100 % ist für eine kleine Portfolio-Anwendung nicht realistisch. Das Ziel von 99,5 % bietet einen sinnvollen Kompromiss zwischen Zuverlässigkeit und dem Aufwand für Betrieb und Wartung. Clientfehler (4xx) werden nicht als Serverfehler gewertet.

### SLO 2 – Antwortzeit der HTTP-Anfragen

- **SLI:** Anteil der HTTP-Anfragen, deren Antwortzeit höchstens 0,5 Sekunden beträgt. Gemessen wird mit der Histogramm-Metrik `flask_http_request_duration_seconds_bucket`.
- **SLI-Abfrage (PromQL):**

  ```promql
  sum(increase(flask_http_request_duration_seconds_bucket{le="0.5"}[30d]))
  /
  clamp_min(sum(increase(flask_http_request_duration_seconds_count[30d])), 1)
  ```

- **SLO:** Mindestens 95 % aller HTTP-Anfragen sollen innerhalb von 0,5 Sekunden beantwortet werden, gemessen über 30 Tage.
- **Error Budget:** 5 % der Anfragen dürfen länger als 0,5 Sekunden dauern.

  Beispiel bei 10'000 Anfragen:
  - Erlaubte langsame Anfragen: 10'000 × 0,05 = 500.
  - Somit dürfen höchstens 500 Anfragen innerhalb von 30 Tagen länger als 0,5 Sekunden dauern.

- **Begründung:** Die Library-App bietet einfache Funktionen zur Verwaltung von Büchern und Mitgliedern. Eine Antwortzeit von höchstens 0,5 Sekunden für mindestens 95 % der Anfragen ist dafür ein sinnvolles Leistungsziel. Ein kleiner Anteil langsamerer Anfragen wird toleriert, damit vorübergehende Lastspitzen nicht sofort als Verletzung des SLO gewertet werden.

## 3 – Eigene Alarmregel

### Bestehenden LaborRegel: HighErrorRate

Die Alarmregel `HighErrorRate` überwacht den Anteil der HTTP-Anfragen, die mit einem Serverfehler (HTTP 5xx) enden.

**Prometheus-Regel:**

```yaml
- alert: HighErrorRate
  expr: |
    (
      sum(rate(flask_http_request_total{status=~"5.."}[5m]))
      /
      sum(rate(flask_http_request_total[5m]))
    ) > 0.05
    and
    sum(rate(flask_http_request_total[5m])) > 0.1
  for: 5m
  labels:
    severity: warning
  annotations:
    summary: "High 5xx error rate on Library"
    description: "More than 5% of requests returned a 5xx status over the last 5 minutes."
    runbook_url: "docs/woche-09/runbooks/high-error-rate.md"
```

**Begründung:**

Die Alarmregel erkennt eine erhöhte Serverfehlerrate in der Library-Anwendung. Wenn mehr als 5 % der HTTP-Anfragen mit einem 5xx-Statuscode beantwortet werden und gleichzeitig mehr als 0,1 Anfragen pro Sekunde eingehen, wird der Alarm ausgelöst.

Die Schwelle von 5 % wurde gewählt, weil einzelne Fehler toleriert werden können, eine dauerhaft erhöhte Fehlerrate aber auf ein Problem in der Anwendung hinweist.

Die Wartezeit (`for: 5m`) verhindert, dass kurzfristige Fehler oder einzelne Ausreisser sofort einen Alarm auslösen. Die Mindest-Anfragerate verhindert Fehlalarme bei sehr geringem Traffic.

HTTP-4xx-Fehler werden bewusst nicht berücksichtigt, da diese normalerweise auf ungültige oder nicht vorhandene Ressourcen beziehungsweise fehlerhafte Client-Anfragen hinweisen.

**Runbook-Skizze:**

1. **Alarm verstehen:** Prüfen, ob die Library-Anwendung tatsächlich eine erhöhte Anzahl von HTTP-5xx-Fehlern zurückgibt.
2. **Alarm überprüfen:** Im Grafana-Dashboard das Panel „Fehlerrate 5xx (Anteil)“ kontrollieren und die Prometheus-Abfrage ausführen.
3. **Logs untersuchen:** Mit `docker compose -f code/docker-compose.observability.yml logs web` die Anwendungslogs auf Fehlermeldungen und Exceptions prüfen.
4. **Erste Massnahme:** Bei einem erkennbaren Fehler die betroffene Anwendung oder Konfiguration überprüfen. Falls erforderlich, die letzte Änderung rückgängig machen und den Container neu erstellen.
5. **Erfolg kontrollieren:** Prüfen, ob die Fehlerrate wieder unter 5 % fällt und der Alarm nach der Auswertungszeit verschwindet.

**Zugehöriges Runbook:** `docs/woche-09/runbooks/high-error-rate.md`

### Eigene zusätzliche Alarmregel: LibraryHighLatencyP99

Die Alarmregel `LibraryHighLatencyP99` ist eine zusätzliche, symptombasierte Regel für die Library-Anwendung. Sie überwacht die p99-Antwortzeit pro Endpunkt und erkennt besonders langsame Anfragen.

**Prometheus-Regel:**

```yaml
- alert: LibraryHighLatencyP99
  expr: |
    histogram_quantile(
      0.99,
      sum by (le, path) (
        rate(flask_http_request_duration_seconds_bucket[5m])
      )
    ) > 2
    and
    sum by (path) (
      rate(flask_http_request_duration_seconds_count[5m])
    ) > 0.1
  for: 5m
  labels:
    severity: warning
  annotations:
    summary: "Very high p99 latency on Library"
    description: "The p99 latency for endpoint {{ $labels.path }} is above 2 seconds over the last 5 minutes."
    runbook_url: "docs/woche-09/runbooks/high-latency-p99.md"
```

**Begründung:**

Die Regel erkennt Endpunkte, bei denen die p99-Antwortzeit über 2 Sekunden liegt. Das bedeutet, dass die langsamsten 1 % der Anfragen besonders lange dauern.

Die Schwelle von 2 Sekunden wurde gewählt, weil sie für die einfachen Buch- und Mitgliederfunktionen der Library-Anwendung eine deutlich erhöhte Antwortzeit darstellt.

Die Wartezeit von 5 Minuten verhindert Alarme bei kurzfristigen Ausreissern. Die Mindest-Anfragerate von 0,1 Requests pro Sekunde pro Endpunkt reduziert Fehlalarme bei sehr geringem Traffic.

**Runbook-Skizze:**

1. **Alarm verstehen:** Prüfen, welcher Library-Endpunkt eine erhöhte p99-Latenz aufweist.
2. **Alarm überprüfen:** Das Grafana-Panel „p99 Latency by Endpoint“ kontrollieren.
3. **Logs untersuchen:** Mit `docker compose -f code/docker-compose.observability.yml logs web` nach Fehlern suchen.
4. **Ursache untersuchen:** Betroffene API-Funktion, Ressourcenverbrauch und aktuelle Änderungen überprüfen.
5. **Erfolg kontrollieren:** Prüfen, ob die p99-Latenz wieder unter 2 Sekunden fällt und der Alarm verschwindet.

**Zugehöriges Runbook:** `docs/woche-09/runbooks/high-latency-p99.md`

## 4 – Trivy-Auswertung

### Container-Security-Scan mit Trivy

Der Container `library:local` wurde mit Trivy 0.74.0 auf bekannte Schwachstellen untersucht. Das Image basiert auf Debian 13.8.

**Scan-Ergebnis:**
- 51 HIGH-Findings in Debian-Systempaketen
- 0 CRITICAL-Findings
- Keine gemeldeten Schwachstellen in den untersuchten Python-Abhängigkeiten
- Insgesamt 87 untersuchte Debian-Pakete

Die Findings betreffen unter anderem `util-linux`, `libsqlite3-0`, `libsystemd0` und `ncurses`. Teilweise wird dieselbe CVE mehreren Paketen eines Paketverbunds zugeordnet.

**Relevante Findings aus dem Scan:**

| CVE | Betroffenes Paket | Schweregrad | Fix-Status laut Scan |
|---|---|---|---|
| CVE-2026-76642 | util-linux | HIGH | Kein Fix angegeben |
| CVE-2026-119374 | libsqlite3-0 | HIGH | Kein Fix angegeben |
| CVE-2026-16742 | libsystemd0 | HIGH | Kein Fix angegeben |

Die drei Findings wurden aufgrund ihrer betroffenen Systemkomponenten für eine nähere Betrachtung ausgewählt. Ein fehlender Fix-Hinweis bedeutet, dass der verwendete Scan keinen verfügbaren Fix ausgewiesen hat.

**Risikobewertung:**

Die Library-Anwendung läuft als nicht privilegierter Benutzer `appuser` mit UID 10001. Die Anwendung verwendet keine SQLite-Datenbank und greift in ihrer normalen Anwendungslogik nicht auf Mount- oder systemd-homed-Funktionen zu. Dadurch ist die unmittelbare Angriffsfläche für einige der gemeldeten Schwachstellen eingeschränkt. Die Schwachstellen im Container-Image bleiben dennoch relevant.

**Einzelbewertung der drei ausgewählten CVEs:**

| CVE | Technischer Hintergrund und Bezug zur Library | Einschätzung und Massnahme |
|---|---|---|
| CVE-2026-76642 – util-linux | Die Schwachstelle betrifft die Mount-Verarbeitung in `libmount`. Unter bestimmten Voraussetzungen können fehlerhafte externe Mount-Helfer privilegierte Nachbearbeitungsschritte auslösen. Die Ausnutzung setzt unter anderem passende Mount-Konfigurationen voraus. Die Library-App führt selbst keine Mount-Operationen aus. | Das Risiko für die normale App-Funktion ist eingeschränkt. Da es sich um eine Schwachstelle mit möglicher lokaler Rechteausweitung handelt, soll das Basisimage aktualisiert werden, sobald ein passender Debian-Fix verfügbar ist. Bis dahin bleibt das Finding dokumentiert und wird bei neuen Scans überprüft. |
| CVE-2026-119374 – libsqlite3-0 | Die Schwachstelle betrifft SQLite mit aktivierter FTS5-Erweiterung und Secure-Delete-Funktion. Eine speziell präparierte Datenbank mit beschädigtem FTS5-Index kann beim entsprechenden Löschvorgang einen Heap-Buffer-Overflow auslösen. Die Library-Anwendung verwendet in ihrer normalen Anwendungslogik keine SQLite-Datenbank. | Die unmittelbare Ausnutzbarkeit über die Library-Funktionen ist daher gering. Das Paket bleibt dennoch Bestandteil des Images und könnte von anderen Systemkomponenten verwendet werden. Empfehlung: Paket aktuell halten und bei neuen Trivy-Scans erneut bewerten. |
| CVE-2026-16742 – libsystemd0 | Die Schwachstelle betrifft `systemd-homed`. Eine lokale, angemeldete Person kann unter bestimmten Voraussetzungen die fehlende Signaturprüfung bei der Verarbeitung von Home-Datensätzen ausnutzen, um lokale Rechte auszuweiten. Die Library verwendet keine systemd-homed-Funktionen und läuft als nicht privilegierter Benutzer. | Die Ausnutzbarkeit über die normale Library-Anwendung ist stark eingeschränkt. Die Schwachstelle sollte trotzdem im Basisimage beobachtet werden. Verfügbare Debian-Sicherheitsupdates sollen eingespielt werden. |

Die Einschätzungen beziehen sich auf die beschriebene Anwendung und ihre normale Laufzeitumgebung. Sie bedeuten nicht, dass die betroffenen Pakete vollständig frei von Risiken sind.

**Maßnahmen:**
- Python-Abhängigkeiten und deren Sicherheitsstatus regelmäßig prüfen.
- Debian-Basisimage und Betriebssystempakete aktuell halten.
- Neue Trivy-Scans nach Image-Rebuilds durchführen.
- Container weiterhin ohne Root-Rechte ausführen.
- Verfügbare Sicherheitsupdates prüfen und dokumentierte Findings erneut bewerten.

Hinweis: Der Scan verwendet Trivy 0.74.0.