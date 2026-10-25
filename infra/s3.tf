# Fragt AWS nach der Konto-ID, damit sie nicht im Code stehen muss.
data "aws_caller_identity" "current" {}

# Merkt sich die Konto-ID als Variable, um sie bequem wiederzuverwenden.
locals {
  account_id = data.aws_caller_identity.current.account_id
}

# Bucket für die Rohdaten, mit Konto-ID im Namen, weil S3-Namen weltweit eindeutig sein müssen.
resource "aws_s3_bucket" "source" {
  bucket        = "pdm-source-${local.account_id}"
  force_destroy = true
}

# Sperrt öffentlichen Zugriff, damit der Bucket auch bei einer Fehlkonfiguration privat bleibt.
resource "aws_s3_bucket_public_access_block" "source" {
  bucket                  = aws_s3_bucket.source.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Verschlüsselt alle Dateien im Bucket, damit die Daten gespeichert nicht lesbar sind SSE-S3.
resource "aws_s3_bucket_server_side_encryption_configuration" "source" {
  bucket = aws_s3_bucket.source.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
# Bucket für den Data Lake; force_destroy erlaubt später ein sauberes terraform destroy, auch wenn Daten drin liegen.
resource "aws_s3_bucket" "lake" {
  bucket        = "pdm-lake-${local.account_id}"
  force_destroy = true
}

# Sperrt öffentlichen Zugriff, damit der Lake auch bei einer Fehlkonfiguration privat bleibt.
resource "aws_s3_bucket_public_access_block" "lake" {
  bucket                  = aws_s3_bucket.lake.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Verschlüsselt alle Dateien im Lake, damit die Daten gespeichert nicht lesbar sind.
resource "aws_s3_bucket_server_side_encryption_configuration" "lake" {
  bucket = aws_s3_bucket.lake.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
