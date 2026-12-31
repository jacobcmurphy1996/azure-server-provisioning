# Azure server provisioning with Terraform and GitHub Actions

Two engineers following the same Azure portal checklist could still produce different server configurations. Our team gave engineers **a consistent way to deploy their own servers with peer approval**. When a configuration came into question, the pull request showed exactly what changed and who approved it.

I co-owned the Terraform module registry with another engineer and helped build and maintain the GitHub Actions pipelines as we modernized an inherited Azure environment.

**[Launch the interactive demo](https://jacobcmurphy1996.github.io/azure-server-provisioning/)** · 90 seconds · [My role](#my-role) · [Technical evidence](#technical-evidence)

## Walkthrough

1. Choose a reporting server or batch worker and open a simulated pull request.
2. Try self-approval, bring in a peer and compare the proposed inputs with the deployment plan.
3. Approve the simulated deployment, inspect the change record and explore the landing zones.

## My role

We inherited a legacy management group outside Terraform. Alongside it, we built a new environment aligned with the Microsoft Cloud Adoption Framework. We separated development, user acceptance testing (UAT) and production subscriptions from connectivity and shared platform services.

Engineers proposed changes on authorized branches. CODEOWNERS identified reviewers for the files involved. Repository rules required peer approval. Using a shared module kept the provisioning process consistent while allowing each workload to specify its own settings.

My security responsibilities included privileged access, Conditional Access and managed identities. I also brought logs into Microsoft Sentinel and configured Azure alerts to open support tickets.

## Technical evidence

[Inspect the offline lab and test instructions](Engineering.md)

| Question | Evidence |
| --- | --- |
| How does a server receive a managed identity? | [Linux VM module and identity attachment](EVIDENCE.md#linux-server) |
| Where do review and deployment controls apply? | [CODEOWNERS, planning and environment approval](EVIDENCE.md#delivery-workflow) |
| What if the plan changes after approval? | [Terraform release model](main.tf) and [13 plan-only tests](tests/release.tftest.hcl) |

The walkthrough uses fictional requests, reviewers and tickets. The sanitized VM and pipeline excerpts come from separate examples. The archived apply job is disabled. The browser simulates deployment and never calls Azure or GitHub.

## Run locally

Download [index.html](index.html) and open it in a browser. The demo runs offline without Azure credentials or Terraform.

The separate production exercise evaluates six conditions using synthetic evidence. A real pipeline must authenticate that evidence and enforce the result.

With Terraform 1.6 or later, run these commands from the project directory. The model uses no providers or cloud resources.

```powershell
terraform init -backend=false -input=false
terraform validate
terraform test
terraform plan -input=false "-var-file=changed.json"
```

The changed plan returns `eligible = false` with `plan` as the blocker. Compare it with [an eligible request](clean.json), [missing UAT approval](skipped.json) and [self-review](self.json). A denied decision is an output value, so a successful Terraform command alone does not authorize deployment.
