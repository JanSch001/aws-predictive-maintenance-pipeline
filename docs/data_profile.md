# Datenprofil: Microsoft Azure Predictive Maintenance

Quelle: Kaggle (arnabbiswas1), Lizenz laut Kaggle "Unknown".
Die Rohdaten liegen nicht im Repo (siehe .gitignore).

| Datei | Datenzeilen | Inhalt |
|---|---|---|
| PdM_machines | 100 | Stammdaten: Modell, Alter |
| PdM_telemetry | 876.100 | stündliche Sensorwerte (volt, rotate, pressure, vibration) |
| PdM_errors | 3.919 | Fehlermeldungen (error1 bis error5) |
| PdM_maint | 3.286 | Wartungen je Komponente (comp1 bis comp4) |
| PdM_failures | 761 | Ausfälle je Komponente |

## Beobachtungen
- Telemetrie: 2015-01-01 06:00 bis 2016-01-01 06:00, 100 Maschinen x 8.761 Stunden, keine Lücken.
- Wartungen enthalten Einträge schon aus 2014.
- Alle Dateien sind über machineID verknüpft.
- Die Telemetrie ist nach machineID und dann nach Zeit sortiert, nicht nach Datum.
- Ausfälle sind selten (ca. 0,09 % der Maschinenstunden).

## Noch zu prüfen
- fehlende Werte, Duplikate, Ausreißer in den Sensorwerten