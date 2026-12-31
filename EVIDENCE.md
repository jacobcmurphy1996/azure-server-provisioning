# Terraform and pipeline evidence

These are selected lines from sanitized examples. Paths and line numbers identify their original locations. The excerpts omit surrounding configuration and cannot be deployed on their own.

## Linux server

The module iterates over server requests. The managed identity is created separately, then included in the VM identity list. Review the assigned scopes for each workload.

**terraform-infra-registry/azure/vm_linux.tf** · line 72

```hcl
module "vm_linux" {
  source              = "./modules/vm_linux"
  for_each            = var.linux_vm
  name                = each.value.name
  location            = module.azure_region.locations[coalesce(try(each.value.region, null), var.region)]
  resource_group_name = each.value.resource_group_name == null ? module.vm_linux_rg[each.key].resource_group_name : each.value.resource_group_name
  size                = each.value.size
```

**terraform-infra-registry/azure/vm_linux.tf** · line 49

```hcl
module "vm_linux_managed_identity" {
  source              = "./modules/managed_identity"
  for_each            = var.linux_vm
  resource_group_name = each.value.resource_group_name == null ? module.vm_linux_rg[each.key].resource_group_name : each.value.resource_group_name
  name                = each.value.identity.name == null ? module.vm_linux_names[each.key].names.identity : each.value.identity.name
  location            = module.azure_region.locations[coalesce(try(each.value.region, null), var.region)]
  scope_ids           = each.value.identity.scope_ids
```

**terraform-infra-registry/azure/vm_linux.tf** · line 102

```hcl
  identity_ids = distinct(concat([module.vm_linux_managed_identity[each.key].managed_identity_id], each.value.identity.ids))
```

## Delivery workflow

CODEOWNERS names the review team. The requirement for approval is a repository setting. The application workflow below illustrates the shared pipeline pattern. It is a separate example from the Linux server configuration.

**terraform-infra-config/.github/CODEOWNERS** · line 1

```text
* @exampleorg/maintainers
```

**terraform-infra-config/.github/workflows/sample2105.yaml** · line 6

```yaml
on:
  push:
    branches: [main]
    paths:
      - azure/subscriptions/product8-dev/central-us/application-runtime/**
```

**terraform-infra-config/.github/workflows/sample2105.yaml** · line 22

```yaml
    uses: exampleorg/pipeline-templates/.github/workflows/azure-terraform-pipeline.yaml@main
```

**pipeline-templates/.github/workflows/azure-terraform-pipeline.yaml** · line 593

```bash
          terraform plan "${replace_args[@]}" -out=tfplan -input=false -detailed-exitcode -lock-timeout=5m
```

The environment approval below is separate from review of the pull request.

**pipeline-templates/.github/workflows/azure-terraform-pipeline.yaml** · line 709

```yaml
  approve:
    needs: plan
    runs-on: ${{ inputs.runs_on }}
    timeout-minutes: 10
    if: ${{ github.ref == 'refs/heads/main' && needs.plan.result == 'success' && inputs.approval_environment != '' && (needs.plan.outputs.has_changes == 'true' || inputs.publish_vpn_profiles) }}
    environment: ${{ inputs.approval_environment }}
```

The leading `false` disables apply in this archived workflow. The final command shows how the saved plan would be consumed.

**pipeline-templates/.github/workflows/azure-terraform-pipeline.yaml** · line 731

```yaml
  apply:
    needs:
      - plan
      - approve
    runs-on: ${{ inputs.runs_on }}
    timeout-minutes: 90
    if: ${{ false && !cancelled() && github.ref == 'refs/heads/main' && needs.plan.result == 'success' && (needs.plan.outputs.has_changes == 'true' || inputs.publish_vpn_profiles) && inputs.approval_environment != '' && needs.approve.result == 'success' }}
```

**pipeline-templates/.github/workflows/azure-terraform-pipeline.yaml** · line 1125

```bash
          terraform apply -auto-approve -input=false -lock-timeout=5m "${apply_args[@]}" tfplan
```
