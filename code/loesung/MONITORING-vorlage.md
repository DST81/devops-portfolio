# MONITORING.md – Taskboard

> Gerüst für die Hausaufgabe Woche 09. Ersetzen Sie alle in `<...>` gesetzten
> Platzhalter durch Ihre eigenen Ergebnisse. Werte bitte aus dem **eigenen**
> Lauf ablesen, nicht raten. Dies ist eine Vorlage, keine Musterlösung.

Autor/in: `<Name>` · Datum: `<Datum>` · App-Version (`taskboard_info`): `<z. B. 1.0.0>`

## 1 – Dashboard-Dokumentation

### Panel: Request-Rate

| Feld | Inhalt |
| --- | --- |
| Metrik | `flask_http_request_total` |
| PromQL | `sum(rate(flask_http_request_total[5m]))` |
| Frage | `<Welche Frage beantwortet das Panel?>` |
| Normalbereich | `<beobachteter Wert im eigenen Lauf, z. B. ~X req/s>` |
| Eingriffsschwelle | `<ab welchem Wert handeln, warum>` |

### Panel: Fehlerrate 5xx

| Feld | Inhalt |
| --- | --- |
| Metrik | `flask_http_request_total` |
| PromQL | `sum(rate(flask_http_request_total{status=~"5.."}[5m])) / sum(rate(flask_http_request_total[5m]))` |
| Frage | `<...>` |
| Normalbereich | `<...>` |
| Eingriffsschwelle | `<...>` |

### Panel: p95-Latenz

| Feld | Inhalt |
| --- | --- |
| Metrik | `flask_http_request_duration_seconds_bucket` |
| PromQL | `histogram_quantile(0.95, sum by (le) (rate(flask_http_request_duration_seconds_bucket[5m])))` |
| Frage | `<...>` |
| Normalbereich | `<...>` |
| Eingriffsschwelle | `<...>` |

### Panel: Version (taskboard_info)

| Feld | Inhalt |
| --- | --- |
| Metrik | `taskboard_info` |
| PromQL | `taskboard_info` |
| Frage | `<...>` |
| Normalbereich | `<...>` |
| Eingriffsschwelle | `<...>` |

### Panel: `<eigenes p95-Panel>`

| Feld | Inhalt |
| --- | --- |
| Metrik | `<...>` |
| PromQL | `<Ihre Abfrage, z. B. mit by (le, path) oder Quantil 0.99>` |
| Frage | `<...>` |
| Normalbereich | `<...>` |
| Eingriffsschwelle | `<...>` |

## 2 – SLOs mit Error Budget

### SLO 1 – `<Verfügbarkeit / Fehlerrate>`

- SLI: `<was genau gemessen wird, welche Metrik>`
- SLO: `<Ziel, z. B. 99,9 % erfolgreich über 30 Tage>`
- Error Budget (Rechenweg): `<z. B. 0,1 % von 43 200 min = 43,2 min>`
- Begründung: `<warum angemessen, warum nicht 100 %>`

### SLO 2 – `<Latenz>`

- SLI: `<...>`
- SLO: `<z. B. 95 % der Anfragen schneller als 300 ms über 30 Tage>`
- Error Budget (Rechenweg): `<...>`
- Begründung: `<...>`

## 3 – Eigene Alarmregel

```yaml
- alert: <Name>
  expr: <PromQL-Bedingung mit echten Metriknamen>
  for: <z. B. 5m>
  labels:
    severity: <warning|critical>
  annotations:
    summary: "<eine Zeile>"
    description: "<Details, gern mit {{ $value }}>"
    runbook_url: "<Platzhalter-URL>"
```

- Begründung: `<welches Symptom, warum Schwelle, warum dieses for>`
- Runbook-Skizze:
  1. `<Was bedeutet der Alarm?>`
  2. `<Wie prüfe ich, ob er echt ist? (Dashboard/Query)>`
  3. `<Erste Massnahme>`
  4. `<...>`

## 4 – Trivy-Auswertung

Scan-Befehl: `trivy image taskboard:local` · Datum: `<Datum>`

### Fund 1

- CVE / Paket / Severity / Fixed Version: `<...>`
- Ausnutzbarkeit in Taskboard: `<konkrete Analyse, nicht nur CVSS>`
- Empfehlung: `<beheben / ignorieren mit Begründung / beobachten>`

### Fund 2

- CVE / Paket / Severity / Fixed Version: `<...>`
- Ausnutzbarkeit in Taskboard: `<...>`
- Empfehlung: `<...>`

### Fund 3

- CVE / Paket / Severity / Fixed Version: `<...>`
- Ausnutzbarkeit in Taskboard: `<...>`
- Empfehlung: `<...>`
