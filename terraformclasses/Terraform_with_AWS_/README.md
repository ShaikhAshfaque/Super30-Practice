# Terraform FastAPI multi-cloud classroom demo

Prerequisites: Terraform, Python, relevant cloud CLI, billing-enabled account and permissions. Use PowerShell. Each cloud has independent local state. Do not delete state before cleanup.

## Local test (from project root)
```
cd app
python -m pip install -r requirements.txt
python -m uvicorn main:app --reload
```
Open http://localhost:8000/docs. Stop with Ctrl+C, then `cd ..`.

## AWS (Mumbai)
Install AWS CLI and Terraform if needed: `winget install Amazon.AWSCLI` and `winget install Hashicorp.Terraform`. Restart terminal.
```
aws configure
aws sts get-caller-identity
cd aws
terraform init
terraform fmt
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
terraform output
```
For SSO use `aws configure sso`, `aws sso login --profile YOUR_PROFILE`, and `$env:AWS_PROFILE = "YOUR_PROFILE"` instead of access keys.
Wait several minutes for startup. Open Swagger and test:
```
Start-Process (terraform output -raw swagger_url)
$url = terraform output -raw api_url
Invoke-RestMethod "$url/health"
Invoke-RestMethod "$url/add?a=10&b=20"
terraform state list
terraform state show aws_instance.fastapi
```
Change instance_type in main.tf to t3.small, run plan and apply to demonstrate update. Change app/main.py to demonstrate instance replacement. Retrieve new IP after changes. Run plan again to demonstrate no changes.
```
terraform plan -destroy
terraform destroy
```
Confirm yes and verify resources are gone in AWS console (Mumbai). Return to root with `cd ..`.

## Azure (Central India)
Install Azure CLI (`winget install Microsoft.AzureCLI`).
```
az login
az account list --output table
az account set --subscription YOUR_SUBSCRIPTION_ID
$env:ARM_SUBSCRIPTION_ID = az account show --query id -o tsv
```
If ~/.ssh/id_rsa.pub does not exist, run `ssh-keygen -t rsa -b 4096` and accept default path. Do not overwrite an existing key.
```
cd azure
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```
Wait for startup, then `Start-Process (terraform output -raw swagger_url)`. Run `terraform plan -destroy` and `terraform destroy` to clean up. Return to root.

## GCP (Mumbai)
Install Google Cloud CLI. Select a billing-enabled project.
```
gcloud auth login
gcloud auth application-default login
gcloud config set project YOUR_PROJECT_ID
gcloud services enable compute.googleapis.com
gcloud auth application-default set-quota-project YOUR_PROJECT_ID
cd gcp
Copy-Item terraform.tfvars.example terraform.tfvars
```
Edit terraform.tfvars with actual project ID.
```
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```
Wait for startup, then `Start-Process (terraform output -raw swagger_url)`. Run `terraform plan -destroy` and `terraform destroy`. The project and enabled API remain.

## Notes
All three examples expose unauthenticated HTTP port 8000 for a temporary demo. No SSH ingress is configured. Do not use for sensitive data or production. Charges may apply; destroy after class. Cloud credentials, permissions, quotas and image availability are prerequisites. Live cloud deployment has not been tested. If startup fails, inspect VM boot logs in the cloud console. With authorized console/remote access, inspect `journalctl -u fastapi` and on AWS/Azure `/var/log/cloud-init-output.log`. Never commit credentials or state.
