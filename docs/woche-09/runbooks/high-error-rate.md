# Runbook: HighErrorRate

## 1. Beschreibung

Der Alert `HighErrorRate` wird ausgelöst, wenn mehr als 5 % der HTTP-Anfragen an die Library-Anwendung während mindestens 5 Minuten mit einem HTTP-Statuscode 5xx beantwortet werden.

## 2. Mögliche Ursachen

- Fehler in der Flask-Anwendung.
- Unerwartete Ausnahmen bei API-Anfragen.
- Probleme bei der Datenbankverbindung.
- Fehler nach einer neuen Anwendungsversion.

## 3. Vorgehen bei einem Alarm

1. Prometheus öffnen: http://localhost:9090/alerts
2. Den Status des Alerts `HighErrorRate` kontrollieren.
3. Anwendungslogs untersuchen:

   `docker compose -f code/docker-compose.observability.yml logs --tail=100 web`

4. Containerstatus prüfen:

   `docker compose -f code/docker-compose.observability.yml ps`

5. Fehlerursache analysieren und beheben.
6. Anschliessend prüfen, ob die Fehlerrate wieder unter 5 % liegt.

## 4. Eskalation

Wenn der Fehler weiterhin besteht, die letzten Änderungen an der Anwendung prüfen und gegebenenfalls die vorherige funktionierende Version wiederherstellen.

## 5. Erfolgskriterium

Der Alert wechselt von `FIRING` zu `INACTIVE`, sobald die Fehlerrate wieder unter dem Grenzwert liegt und die Alert-Bedingung nicht mehr erfüllt ist.