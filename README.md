# Azure server provisioning with Terraform and GitHub Actions

**[Launch the 90-second demo](https://jacobcmurphy1996.github.io/azure-server-provisioning/)** · [Explore the Terraform and pipeline code](EVIDENCE.md)

I helped my team modernize an inherited Azure environment. One challenge was consistency. Two engineers could follow the same checklist in the Azure portal and still end up with different server configurations.

**I co-owned the Terraform module registry with another engineer** and helped build and maintain the GitHub Actions pipelines. With shared modules, engineers could provision their own servers from a common template after peer review. Each pull request recorded what changed and who approved it.

## Try the 90-second walkthrough

For offline use, download [index.html](index.html) and open it in your browser. The walkthrough works offline without an Azure account, GitHub credentials or Terraform.

1. Choose a reporting server or batch worker and open a simulated pull request.
2. Try **self-approval**, then bring in a peer. Compare the proposed inputs with the plan.
3. Approve the simulated deployment and inspect the change record. Open the sample support ticket to see how an operator would investigate missing logs.
4. Explore the landing zones to see where the server belongs.

Select **View code** at any step to inspect the relevant Terraform or GitHub Actions excerpt.

## How our team organized Azure

We inherited a legacy management group outside Terraform. Alongside it, we built a new environment aligned with the Microsoft Cloud Adoption Framework. We separated development, user acceptance testing (UAT) and production subscriptions from connectivity and shared platform services.

Engineers proposed changes on authorized branches. CODEOWNERS identified reviewers for the files involved. Repository rules required peer approval. Using a shared module kept the provisioning process consistent while allowing each workload to specify its own settings.

My security responsibilities included privileged access, Conditional Access and managed identities. I also brought logs into Microsoft Sentinel and configured Azure alerts to open support tickets.

## Inspect the engineering

| Question | Evidence |
| --- | --- |
| How does a server receive a managed identity? | [Linux VM module and identity attachment](EVIDENCE.md#linux-server) |
| Where do review and deployment controls apply? | [CODEOWNERS, planning and environment approval](EVIDENCE.md#delivery-workflow) |
| What if the plan changes after approval? | [Terraform release model](main.tf) and [13 plan-only tests](tests/release.tftest.hcl) |

The walkthrough uses fictional requests, reviewers and tickets. The sanitized VM and pipeline excerpts come from separate examples. The archived apply job is disabled. The browser simulates deployment and never calls Azure or GitHub.

## Run the optional release checks

The separate production exercise evaluates six conditions using synthetic evidence. A real pipeline must authenticate that evidence and enforce the result.

With Terraform 1.6 or later, run these commands from the project directory. The model uses no providers or cloud resources.

```powershell
terraform init -backend=false -input=false
terraform validate
terraform test
terraform plan -input=false "-var-file=changed.json"
```

The changed plan returns `eligible = false` with `plan` as the blocker. Compare it with [an eligible request](clean.json), [missing UAT approval](skipped.json) and [self-review](self.json). A denied decision is an output value, so a successful Terraform command alone does not authorize deployment.
