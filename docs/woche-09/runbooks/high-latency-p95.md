# Runbook: HighLatencyP95

## 1. Beschreibung

Der Alert `HighLatencyP95` wird ausgelöst, wenn die 95. Perzentil-Antwortzeit während mindestens fünf Minuten über einer Sekunde liegt.

## 2. Mögliche Ursachen

- Langsame Verarbeitung von API-Anfragen.
- Hohe CPU- oder Speicherauslastung.
- Verzögerungen bei Datenbankzugriffen.
- Zu hohe Anzahl gleichzeitiger Anfragen.

## 3. Vorgehen bei einem Alarm

1. Grafana-Dashboard öffnen: http://localhost:3000
2. Das Panel `p95-Latenz` untersuchen.
3. Langsame Endpunkte identifizieren.
4. Containerstatus kontrollieren:

   `docker compose -f code/docker-compose.observability.yml ps`

5. Anwendungslogs untersuchen:

   `docker compose -f code/docker-compose.observability.yml logs --tail=100 web`

6. Ursache analysieren und gegebenenfalls Anwendung oder Ressourcen optimieren.

## 4. Erfolgskriterium

Die p95-Antwortzeit liegt wieder unter einer Sekunde und der Alert wechselt zu `INACTIVE`.