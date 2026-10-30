# Glue database as namespace for the raw tables
resource "aws_glue_catalog_database" "raw" {
  name        = "pdm_raw"
  description = "Raw CSV tables over lake/raw"
}

# Athena workgroup with fixed result location and cost limit
resource "aws_athena_workgroup" "pdm" {
  name          = "pdm"
  force_destroy = true

  configuration {
    # Clients such as dbt may set their own output location for table data
    enforce_workgroup_configuration = false

    # Cancel queries that scan more than 1 GB
    bytes_scanned_cutoff_per_query = 1073741824

    result_configuration {
      # Query results are stored in the lake bucket
      output_location = "s3://${aws_s3_bucket.lake.bucket}/athena-results/"

      encryption_configuration {
        encryption_option = "SSE_S3"
      }
    }
  }
}