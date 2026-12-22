# Runbook: LibraryHighLatencyP99

## Bedeutung des Alarms

Der Alarm `LibraryHighLatencyP99` wird ausgelöst, wenn die p99-Antwortzeit eines Library-Endpunkts länger als 2 Sekunden ist und ausreichend Anfragen eingehen. Das bedeutet, dass die langsamsten 1 % der Anfragen besonders lange dauern.

## Prüfung und erste Massnahmen

1. **Alarm prüfen:** In Prometheus unter `/alerts` kontrollieren, welcher Endpunkt betroffen ist.
2. **Dashboard untersuchen:** Im Grafana-Panel „p99 Latency by Endpoint“ die betroffene Route identifizieren.
3. **Logs prüfen:** Mit `docker compose -f code/docker-compose.observability.yml logs web` nach Fehlern oder auffälligen Verarbeitungsschritten suchen.
4. **Ursache untersuchen:** Betroffene API-Funktion, Ressourcenverbrauch und aktuelle Änderungen überprüfen.
5. **Erfolg kontrollieren:** Prüfen, ob die p99-Latenz wieder unter 2 Sekunden fällt und der Alarm verschwindet.