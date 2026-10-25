# Liefert pro Aufruf einen Tag aus dem Quell-Bucket in den Lake (simulierte tägliche Lieferung).
import os
from datetime import date, timedelta

import boto3
from botocore.exceptions import ClientError

s3 = boto3.client("s3")
ssm = boto3.client("ssm")

# Namen kommen aus Umgebungsvariablen, damit sie nicht im Code stehen
SOURCE_BUCKET = os.environ["SOURCE_BUCKET"]
LAKE_BUCKET = os.environ["LAKE_BUCKET"]
PARAM_NAME = os.environ["PARAM_NAME"]

# Tabellen, die pro Tag geliefert werden
TABLES = ["telemetry", "errors", "maint", "failures"]


def copy_day(day):
    copied = []
    for table in TABLES:
        key = f"{table}/dt={day}/{table}.csv"
        try:
            # Kopie innerhalb von S3; derselbe Tag überschreibt dieselbe Datei, es entstehen keine Duplikate
            s3.copy_object(
                Bucket=LAKE_BUCKET,
                Key=f"raw/{key}",
                CopySource={"Bucket": SOURCE_BUCKET, "Key": key},
            )
            copied.append(table)
        except ClientError as err:
            # Tage ohne Ereignisse haben keine Datei, das ist normal
            if err.response["Error"]["Code"] != "NoSuchKey":
                raise
    return copied


def lambda_handler(event, context):
    # Letzten gelieferten Tag lesen und den nächsten bestimmen
    last = ssm.get_parameter(Name=PARAM_NAME)["Parameter"]["Value"]
    day = (date.fromisoformat(last) + timedelta(days=1)).isoformat()
    copied = copy_day(day)
    # Ohne Telemetrie ist der Tag ungültig; Abbruch, bevor der Parameter weitergesetzt wird
    if "telemetry" not in copied:
        raise ValueError(f"Keine Telemetrie für {day}")
    # Parameter erst nach erfolgreicher Kopie weitersetzen
    ssm.put_parameter(Name=PARAM_NAME, Value=day, Type="String", Overwrite=True)
    return {"day": day, "tables": copied}
