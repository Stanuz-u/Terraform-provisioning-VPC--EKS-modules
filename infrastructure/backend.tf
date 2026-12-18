terraform {
  backend "s3" {
    bucket       = "stanleyuzy"
    key          = "retail-store/dev/terraform.tfstate"
    region       = "eu-north-1"
    use_lockfile = true
  }
}