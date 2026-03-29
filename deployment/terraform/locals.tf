locals {
  # Used as VPC name and as prefix for subnet names (e.g. project-vpc-public-eu-west-2a).
  name    = "eks-mysite"
  domain  = "mysite.com"
  region  = "eu-west-2"
  cluster = "eks-tomcat-app"

  tags = {
    Environment = "prod"
    Project     = "EKS"
    Owner       = "mysite"
  }
}