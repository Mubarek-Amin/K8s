locals {
  name   = "lab"
  domain = "lab.amin-mubarek.com"
  region = "eu-west-2"

  tags = {
    Environment = "sandbox"
    Project     = "EKS Advannced Lab"
    Owner       = "Amin"
  }

}