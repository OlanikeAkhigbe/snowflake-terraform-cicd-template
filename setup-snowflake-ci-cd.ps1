# Move to the root of your cloned repo before running this script

# Create folders
New-Item -ItemType Directory -Force -Path ".github\workflows"
New-Item -ItemType Directory -Force -Path "terraform"

# Create GitHub Actions workflow file
$workflowContent = @"
name: "Terraform CI/CD for Snowflake"

on:
  push:
    branches:
      - main
  pull_request:
    branches:
      - main

jobs:
  terraform:
    name: Terraform Plan & Apply
    runs-on: ubuntu-latest
    env:
      SNOWFLAKE_ACCOUNT: `\${{ secrets.SNOWFLAKE_ACCOUNT }}
      SNOWFLAKE_PRIVATE_KEY: `\${{ secrets.SNOWFLAKE_PRIVATE_KEY }}
      SNOWFLAKE_PRIVATE_KEY_PASSPHRASE: `\${{ secrets.SNOWFLAKE_PRIVATE_KEY_PASSPHRASE }}
      SNOWFLAKE_USER: `\${{ secrets.SNOWFLAKE_USER }}
      SNOWFLAKE_ROLE: `\${{ secrets.SNOWFLAKE_ROLE }}

    steps:
      - name: Checkout
        uses: actions/checkout@v3

      - name: Setup Terraform
        uses: hashicorp/setup-terraform@v2

      - name: Terraform Init
        run: terraform init
        working-directory: ./terraform

      - name: Terraform Validate
        run: terraform validate
        working-directory: ./terraform

      - name: Terraform Plan
        run: terraform plan -out=tfplan
        working-directory: ./terraform

      - name: Terraform Apply
        if: github.event_name == 'push'
        run: terraform apply -auto-approve tfplan
        working-directory: ./terraform
"@

Set-Content -Path ".github\workflows\terraform.yml" -Value $workflowContent

# Create Terraform main.tf
$mainTf = @"
terraform {
  required_providers {
    snowflake = {
      source  = "Snowflake-Labs/snowflake"
      version = "~> 0.68"
    }
  }
}

provider "snowflake" {
  account     = var.snowflake_account
  username    = var.snowflake_user
  private_key = file(var.snowflake_private_key)
  role        = var.snowflake_role
}

resource "snowflake_database" "example" {
  name = "CI_CD_DEMO_DB"
}

resource "snowflake_schema" "example_schema" {
  name     = "APP"
  database = snowflake_database.example.name
}
"@

Set-Content -Path "terraform\main.tf" -Value $mainTf

# Create variables.tf
$variablesTf = @"
variable "snowflake_account" {
  description = "Snowflake account locator"
  type        = string
}

variable "snowflake_user" {
  description = "Snowflake user"
  type        = string
}

variable "snowflake_private_key" {
  description = "Path to Snowflake private key file"
  type        = string
  default     = "key.p8"
}

variable "snowflake_role" {
  description = "Snowflake role to use"
  type        = string
  default     = "SYSADMIN"
}
"@

Set-Content -Path "terraform\variables.tf" -Value $variablesTf

# Create outputs.tf
$outputsTf = @"
output "snowflake_database" {
  value = snowflake_database.example.name
}
"@

Set-Content -Path "terraform\outputs.tf" -Value $outputsTf

# Create backend.tf
$backendTf = @"
terraform {
  backend "s3" {
    bucket = "your-tfstate-bucket"
    key    = "snowflake/cicd/terraform.tfstate"
    region = "us-east-1"
  }
}
"@

Set-Content -Path "terraform\backend.tf" -Value $backendTf

# Create .gitignore
$gitignore = @"
# Terraform files
*.tfstate
*.tfstate.*
.terraform/
crash.log

# OS files
.DS_Store
Thumbs.db
"@

Set-Content -Path ".gitignore" -Value $gitignore

# Update README.md
$readme = @"
# Snowflake Terraform CI/CD

Automated Snowflake infrastructure deployment using Terraform + GitHub Actions.

## Setup

1. Fork or clone this repo
2. Add GitHub Secrets:
   - SNOWFLAKE_ACCOUNT
   - SNOWFLAKE_USER
   - SNOWFLAKE_ROLE
   - SNOWFLAKE_PRIVATE_KEY
   - SNOWFLAKE_PRIVATE_KEY_PASSPHRASE
3. Commit and push
4. GitHub Actions will run Terraform plan + apply
"@

Set-Content -Path "README.md" -Value $readme

Write-Host "✅ All files and folders have been created! You can now git add, commit, and push."
