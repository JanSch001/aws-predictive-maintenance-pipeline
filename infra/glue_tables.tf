# Column definitions of the partitioned raw tables (order matches the CSV header)
locals {
  raw_tables = {
    telemetry = [
      { name = "datetime", type = "string" },
      { name = "machineid", type = "int" },
      { name = "volt", type = "double" },
      { name = "rotate", type = "double" },
      { name = "pressure", type = "double" },
      { name = "vibration", type = "double" },
    ]
    errors = [
      { name = "datetime", type = "string" },
      { name = "machineid", type = "int" },
      { name = "errorid", type = "string" },
    ]
    maint = [
      { name = "datetime", type = "string" },
      { name = "machineid", type = "int" },
      { name = "comp", type = "string" },
    ]
    failures = [
      { name = "datetime", type = "string" },
      { name = "machineid", type = "int" },
      { name = "failure", type = "string" },
    ]
  }
}

# Keeps the existing telemetry table instead of recreating it
moved {
  from = aws_glue_catalog_table.telemetry
  to   = aws_glue_catalog_table.raw["telemetry"]
}

# One Glue table per entry in local.raw_tables (CSV, one folder per day)
resource "aws_glue_catalog_table" "raw" {
  for_each = local.raw_tables

  name          = each.key
  database_name = aws_glue_catalog_database.raw.name
  table_type    = "EXTERNAL_TABLE"

  parameters = {
    "classification"         = "csv"
    "skip.header.line.count" = "1"

    # Partition projection: Athena derives the dt folders from the date range
    "projection.enabled"        = "true"
    "projection.dt.type"        = "date"
    "projection.dt.format"      = "yyyy-MM-dd"
    "projection.dt.range"       = "2015-01-01,2016-12-31"
    "storage.location.template" = "s3://${aws_s3_bucket.lake.bucket}/raw/${each.key}/dt=$${dt}/"
  }

  # dt comes from the folder name, not from the file
  partition_keys {
    name = "dt"
    type = "string"
  }

  storage_descriptor {
    location      = "s3://${aws_s3_bucket.lake.bucket}/raw/${each.key}/"
    input_format  = "org.apache.hadoop.mapred.TextInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.HiveIgnoreKeyTextOutputFormat"

    ser_de_info {
      serialization_library = "org.apache.hadoop.hive.serde2.lazy.LazySimpleSerDe"
      parameters = {
        "field.delim" = ","
      }
    }

    # One columns block per column of the current table
    dynamic "columns" {
      for_each = each.value
      content {
        name = columns.value.name
        type = columns.value.type
      }
    }
  }
}

# Machine master data: CSV with quoted values, no partitions
resource "aws_glue_catalog_table" "machines" {
  name          = "machines"
  database_name = aws_glue_catalog_database.raw.name
  table_type    = "EXTERNAL_TABLE"

  parameters = {
    "classification"         = "csv"
    "skip.header.line.count" = "1"
  }

  storage_descriptor {
    location      = "s3://${aws_s3_bucket.lake.bucket}/raw/machines/"
    input_format  = "org.apache.hadoop.mapred.TextInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.HiveIgnoreKeyTextOutputFormat"

    # OpenCSVSerde strips the quotes; all columns are read as text
    ser_de_info {
      serialization_library = "org.apache.hadoop.hive.serde2.OpenCSVSerde"
      parameters = {
        "separatorChar" = ","
        "quoteChar"     = "\""
        "escapeChar"    = "\\"
      }
    }

    columns {
      name = "machineid"
      type = "string"
    }
    columns {
      name = "model"
      type = "string"
    }
    columns {
      name = "age"
      type = "string"
    }
  }
}