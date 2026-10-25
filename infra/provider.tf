provider "aws" {
  region  = "eu-central-1"
  profile = "pdm"

  default_tags {
    tags = {
      project = "pdm-pipeline"
    }
  }
}
