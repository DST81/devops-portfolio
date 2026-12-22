# Runbook: LibraryDown

## 1. Beschreibung

Der Alert `LibraryDown` wird ausgelöst, wenn Prometheus das Library-Ziel während mindestens einer Minute nicht erreichen kann.

## 2. Mögliche Ursachen

- Der Web-Container wurde beendet.
- Die Flask-Anwendung ist abgestürzt.
- Der Container ist nicht erreichbar.
- Die Metrics-Schnittstelle `/metrics` funktioniert nicht.

## 3. Vorgehen bei einem Alarm

1. Prometheus öffnen: http://localhost:9090/targets
2. Den Status des Library-Targets prüfen.
3. Containerstatus kontrollieren:

   `docker compose -f code/docker-compose.observability.yml ps`

4. Anwendungslogs untersuchen:

   `docker compose -f code/docker-compose.observability.yml logs --tail=100 web`

5. Health-Endpunkt testen:

   `curl http://localhost:8001/health`

6. Ursache beheben und erneut prüfen, ob das Prometheus-Target `UP` ist.

## 4. Erfolgskriterium

Das Library-Target wird wieder als `UP` angezeigt und der Alert wechselt zu `INACTIVE`.