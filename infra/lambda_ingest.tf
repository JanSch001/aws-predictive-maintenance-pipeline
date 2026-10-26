# Rolle der Lambda; die Vertrauensrichtlinie erlaubt nur dem Lambda-Dienst, sie zu übernehmen.
resource "aws_iam_role" "ingest_day" {
  name = "pdm-ingest-day"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

# Rechte der Lambda, nur auf die benötigten Buckets und den einen Parameter (geringste Rechte).
resource "aws_iam_role_policy" "ingest_day" {
  name = "pdm-ingest-day-access"
  role = aws_iam_role.ingest_day.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # Quelldateien lesen
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = "${aws_s3_bucket.source.arn}/*"
      },
      {
        # Ohne dieses Recht meldet S3 bei fehlenden Dateien AccessDenied statt NoSuchKey
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = aws_s3_bucket.source.arn
      },
      {
        # Kopien nur in den raw-Bereich des Lakes schreiben
        Effect   = "Allow"
        Action   = ["s3:PutObject"]
        Resource = "${aws_s3_bucket.lake.arn}/raw/*"
      },
      {
        # Nur den einen Parameter lesen und weitersetzen
        Effect   = "Allow"
        Action   = ["ssm:GetParameter", "ssm:PutParameter"]
        Resource = aws_ssm_parameter.last_loaded_day.arn
      }
    ]
  })
}

# Fertige AWS-Richtlinie, die der Lambda das Schreiben von Logs erlaubt.
resource "aws_iam_role_policy_attachment" "ingest_day_logs" {
  role       = aws_iam_role.ingest_day.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Verpackt handler.py als ZIP, weil Lambda den Code als Archiv erwartet.
data "archive_file" "ingest_day" {
  type        = "zip"
  source_file = "${path.module}/../lambdas/ingest_day/handler.py"
  output_path = "${path.module}/ingest_day.zip"
}

# Log-Gruppe mit begrenzter Aufbewahrung, damit alte Logs keine Kosten verursachen.
resource "aws_cloudwatch_log_group" "ingest_day" {
  name              = "/aws/lambda/pdm-ingest-day"
  retention_in_days = 14
}

# Die Lambda; die Bucket- und Parameternamen kommen aus Terraform und stehen nicht im Code.
resource "aws_lambda_function" "ingest_day" {
  function_name    = "pdm-ingest-day"
  role             = aws_iam_role.ingest_day.arn
  runtime          = "python3.12"
  handler          = "handler.lambda_handler"
  filename         = data.archive_file.ingest_day.output_path
  source_code_hash = data.archive_file.ingest_day.output_base64sha256
  timeout          = 60
  memory_size      = 128

  environment {
    variables = {
      SOURCE_BUCKET = aws_s3_bucket.source.id
      LAKE_BUCKET   = aws_s3_bucket.lake.id
      PARAM_NAME    = aws_ssm_parameter.last_loaded_day.name
    }
  }

  depends_on = [aws_cloudwatch_log_group.ingest_day]
}