terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Remote state: uncomment, then run
  #   terraform init -backend-config=backend.hcl -migrate-state
  # backend "s3" {}
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      env        = "lab"
      owner      = "mike"
      managed-by = "terraform"
    }
  }
}

locals {
  name = "lab"
}

module "network" {
  source = "../../modules/aws-network"

  name       = local.name
  admin_cidr = var.admin_cidr
  public_subnets = {
    a = { cidr = "10.20.1.0/24", az = "${var.region}a" }
  }
}

# Latest Amazon Linux 2023 AMI, looked up from SSM instead of hard-coding an ID
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# --- Bucket the instance is allowed to read ---
resource "aws_s3_bucket" "logs" {
  bucket_prefix = "lab-logs-"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "logs" {
  bucket                  = aws_s3_bucket.logs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --- IAM role so the instance reads S3 without access keys ---
data "aws_iam_policy_document" "ec2_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ec2" {
  name               = "role-${local.name}-ec2"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json
}

data "aws_iam_policy_document" "s3_read" {
  statement {
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.logs.arn]
  }
  statement {
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.logs.arn}/*"]
  }
}

resource "aws_iam_role_policy" "s3_read" {
  name   = "s3-read-logs"
  role   = aws_iam_role.ec2.id
  policy = data.aws_iam_policy_document.s3_read.json
}

resource "aws_iam_instance_profile" "ec2" {
  name = "profile-${local.name}-ec2"
  role = aws_iam_role.ec2.name
}

resource "aws_key_pair" "admin" {
  key_name   = "key-${local.name}"
  public_key = file(pathexpand(var.ssh_public_key_path))
}

resource "aws_instance" "vm" {
  ami                    = data.aws_ssm_parameter.al2023.value
  instance_type          = var.instance_type
  subnet_id              = module.network.public_subnet_ids["a"]
  vpc_security_group_ids = [module.network.ssh_security_group_id]
  iam_instance_profile   = aws_iam_instance_profile.ec2.name
  key_name               = aws_key_pair.admin.key_name

  metadata_options {
    http_tokens = "required" # IMDSv2 only
  }

  tags = { Name = "vm-${local.name}-01" }
}
