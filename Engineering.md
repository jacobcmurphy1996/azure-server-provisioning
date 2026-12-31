# A consistent server request with a separate approval check

I co-maintained a Terraform module registry and helped build review pipelines. Engineers could request infrastructure using a shared configuration. The team could trace a change to its author and reviewer. The [archived excerpts](EVIDENCE.md) show the original pattern. This lab reconstructs a smaller Linux module and a validation-only workflow.

## What to review

- [Server module](modules/linux_vm/main.tf) creates a user-assigned identity, private NIC, an association to an existing security group and a Linux VM. A reporting server and a batch worker use different sizes. Both use SSH keys, secure boot and vTPM. The example does not grant Azure roles.
- [Mock plans](modules/linux_vm/tests/server.tftest.hcl) exercise development, UAT and production requests and five invalid inputs. The fixture uses an intentionally disposable public key and fictional Azure IDs. The environments in the lab are labels. In the deployed architecture we used separate subscriptions.
- [Release gates](main.tf) evaluate the supplied branch, reviewer, approval history, revision and plan digest. This evaluates a scenario. It cannot establish the authenticity of reviewer identities or approvals.
- [Workflow](.github/workflows/validate.yml) runs the [Bash checks](validate.sh) with read-only repository permissions. No Azure credentials, cloud backend or apply job. The [ownership template](.github/CODEOWNERS.example) is intentionally inactive. Required reviewers and branch restrictions must be configured separately.

## Reproduce locally

Run **bash validate.sh** from the repository root using Terraform 1.17.3 and Bash. Initialization downloads the locked AzureRM provider. All Terraform tests use plan mode. The module tests use a mock provider. No Azure sign-in is needed.

Mock plans do not verify VM size availability, image compatibility, SSH access, effective security group rules or live permissions. A production rollout also needs a tested image version, patching and backup policies, monitoring, an authorized private access path and a verified rollback plan.
