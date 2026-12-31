terraform {
  required_version = ">= 1.6.0"
}

variable "environment" {
  type     = string
  nullable = false
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}

variable "release" {
  type = object({
    revision         = string
    branch           = string
    author           = string
    reviewer         = string
    approval_gate    = string
    approved_digest  = string
    candidate_digest = string
    checks_passed    = bool
    prior_approvals = list(object({
      stage    = string
      revision = string
    }))
  })
  nullable = false
  validation {
    condition = try(alltrue([
      can(regex("^[a-f0-9]{40}$", var.release.revision)),
      can(regex("^[a-f0-9]{64}$", var.release.approved_digest)),
      can(regex("^[a-f0-9]{64}$", var.release.candidate_digest)),
      trimspace(var.release.author) != "",
      trimspace(var.release.reviewer) != "",
      var.release.checks_passed != null,
      var.release.prior_approvals != null
    ]), false)
    error_message = "Supply a commit, two SHA-256 digests, named participants, check status and stage history."
  }
}

locals {
  stages = { dev = [], uat = ["dev"], prod = ["dev", "uat"] }
  prior  = lookup(local.stages, var.environment, [])
  gates = {
    branch      = var.release.branch == "main"
    checks      = var.release.checks_passed == true
    reviewer    = lower(trimspace(var.release.author)) != lower(trimspace(var.release.reviewer))
    environment = var.release.approval_gate == "approval-app-${var.environment}"
    plan        = var.release.approved_digest == var.release.candidate_digest
    history = try(length(var.release.prior_approvals) == length(local.prior) && alltrue([
      for i, entry in var.release.prior_approvals :
      entry.stage == local.prior[i] && entry.revision == var.release.revision
    ]), false)
  }
  blocked = [for name, ok in local.gates : name if !ok]
}

output "decision" {
  value = {
    eligible   = length(local.blocked) == 0
    blocked_by = local.blocked
    target     = "app-${var.environment}"
  }
}
