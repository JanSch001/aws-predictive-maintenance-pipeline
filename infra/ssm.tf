# Merkt sich den zuletzt gelieferten Tag; die Lambda liest den Wert und setzt ihn weiter.
resource "aws_ssm_parameter" "last_loaded_day" {
  name  = "/pdm/last_loaded_day"
  type  = "String"
  value = "2015-11-30" # Startwert: Ende der Historie, die als Backfill geladen wird

  # Terraform setzt den Startwert nur einmal, spätere Änderungen durch die Lambda bleiben bestehen.
  lifecycle {
    ignore_changes = [value]
  }
}
