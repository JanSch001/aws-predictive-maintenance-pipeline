# Teilt die Kaggle-CSVs in Tagesdateien (Simulation einer täglichen Lieferung).
import shutil
from pathlib import Path

import pandas as pd

RAW = Path("data/raw")  # Eingabe
OUT = Path("data/daily")  # Ausgabe, von Git ignoriert

# Tabellen mit Zeitstempel, werden pro Tag geteilt
TABLES = {
    "telemetry": "PdM_telemetry.csv",
    "errors": "PdM_errors.csv",
    "maint": "PdM_maint.csv",
    "failures": "PdM_failures.csv",
}


def split_table(name, filename):
    df = pd.read_csv(RAW / filename, parse_dates=["datetime"])
    # Tag als Text, wird für den Ordnernamen gebraucht
    df["dt"] = df["datetime"].dt.strftime("%Y-%m-%d")
    for day, part in df.groupby("dt"):
        # Ordnername dt=YYYY-MM-DD, so erkennt Athena später die Aufteilung nach Datum
        folder = OUT / name / f"dt={day}"
        folder.mkdir(parents=True, exist_ok=True)
        part.drop(columns="dt").to_csv(folder / f"{name}.csv", index=False)
    print(name, len(df), "Zeilen,", df["dt"].nunique(), "Tage")


def main():
    for name, filename in TABLES.items():
        split_table(name, filename)
    # Stammdaten ändern sich nicht, daher eine einzelne Datei
    folder = OUT / "machines"
    folder.mkdir(parents=True, exist_ok=True)
    shutil.copy(RAW / "PdM_machines.csv", folder / "machines.csv")
    print("machines kopiert")


# Nur beim direkten Aufruf ausführen
if __name__ == "__main__":
    main()