# Bank XYZ Terraform Workspace (Sanitized)

This repository has been cleaned to remove sensitive artifacts and keep only core infrastructure code.

## What Was Cleaned

- Removed all committed keys and key-like files (`.pem`, `.pub`, private key outputs).
- Removed local state artifacts (`.tfstate`, backups, local `.terraform` cache).
- Removed non-essential documentation markdown files (kept only this `README.md`).
- Removed ad-hoc PowerShell utility scripts from root.
- Removed duplicate/legacy subproject folder (`terraform/`).
- Extracted embedded HTML from Terraform heredocs into dedicated template files.

## Current Structure

```text
.
|-- .terraform.lock.hcl
|-- main.tf
|-- outputs.tf
|-- providers.tf
|-- terraform.tfvars.example
|-- variables.tf
`-- modules/
    |-- app1_internet_banking/
    |   |-- main.tf
    |   |-- outputs.tf
    |   |-- variables.tf
    |   `-- templates/
    |       `-- index.html.tftpl
    |-- app2_hr_app/
    |   |-- main.tf
    |   |-- outputs.tf
    |   `-- variables.tf
    |-- app3_api_mobile/
    |   |-- main.tf
    |   |-- outputs.tf
    |   `-- variables.tf
    |-- app4_data_warehouse/
    |   |-- main.tf
    |   |-- outputs.tf
    |   `-- variables.tf
    |-- app5_marketing_site/
    |   |-- main.tf
    |   |-- outputs.tf
    |   |-- variables.tf
    |   `-- templates/
    |       |-- index.html
    |       `-- simple-index.html
    `-- networking/
```

## Security Notes

- No static credentials should be committed.
- Keep real values in ignored local files or secret managers.
- For database credentials, pass sensitive variables at runtime.

## Deploy

1. Create values file from template:

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
```

2. Provide required sensitive values (for example, `database_password` if required by module wiring).

3. Run Terraform:

```powershell
terraform init
terraform plan
terraform apply
```

## UI Templates

- Internet Banking UI template:
  - `modules/app1_internet_banking/templates/index.html.tftpl`
- Marketing UI templates:
  - `modules/app5_marketing_site/templates/index.html`
  - `modules/app5_marketing_site/templates/simple-index.html`

These are now separated from Terraform logic for easier maintenance.
