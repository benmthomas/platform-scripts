# Infrastructure & Azure Scripts

This repository contains scripts for managing infrastructure as code and Azure resources.

## Directory Structure

- [iac/](iac/) - Infrastructure as Code state management scripts
- [azure/](azure/) - Azure-specific utility scripts

## Scripts

### IaC State Management

**[iac/tf_state_rm.sh](iac/tf_state_rm.sh)** - Remove resources from Terraform/OpenTofu/Terragrunt state files.

**Features:**
- Auto-detects available tools (terraform, tofu, or terragrunt)
- Creates automatic state backups before removal
- Batch processing with progress tracking
- Flexible argument handling

**Usage:**
```bash
./iac/tf_state_rm.sh                    # Uses states_to_remove.txt with auto-detect
./iac/tf_state_rm.sh terraform          # Uses states_to_remove.txt with terraform
./iac/tf_state_rm.sh tofu              # Uses states_to_remove.txt with tofu
./iac/tf_state_rm.sh myfile.txt         # Uses myfile.txt with auto-detect
./iac/tf_state_rm.sh myfile.txt tofu    # Uses myfile.txt with tofu
```

**State File Format:**
Create a text file with one resource address per line:
```
module.prod.azurerm_storage_account.example
azurerm_resource_group.main
# Comments are supported
module.vpc.aws_subnet.private[0]
```

### Azure Storage

**[azure/copy-storage-data-azcopy.sh](azure/copy-storage-data-azcopy.sh)** - Copy blob data between Azure storage accounts using AzCopy.

**Prerequisites:**
- Azure CLI installed and authenticated
- [AzCopy v10+](https://learn.microsoft.com/en-us/azure/storage/common/storage-use-azcopy-v10) installed

## Security Notes

- Never commit sensitive files (credentials, keys, tfvars with secrets)
- State files and backups are excluded via `.gitignore`
- Review files before committing to avoid exposing sensitive data
- Use `git status` to verify what will be committed

## Getting Started

1. Clone this repository
2. Make scripts executable:
   ```bash
   chmod +x iac/tf_state_rm.sh
   chmod +x azure/copy-storage-data-azcopy.sh
   ```
3. Ensure required tools are installed (terraform/tofu/terragrunt, Azure CLI, AzCopy)
