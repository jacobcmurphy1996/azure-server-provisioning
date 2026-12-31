variables {
  environment = "prod"
  release = {
    "revision" : "1111111111111111111111111111111111111111",
    "branch" : "main",
    "author" : "builder",
    "reviewer" : "approver",
    "approval_gate" : "approval-app-prod",
    "approved_digest" : "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
    "candidate_digest" : "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
    "checks_passed" : true,
    "prior_approvals" : [
      {
        "stage" : "dev",
        "revision" : "1111111111111111111111111111111111111111"
      },
      {
        "stage" : "uat",
        "revision" : "1111111111111111111111111111111111111111"
      }
    ]
  }
}

run "production" {
  command = plan
  assert {
    condition     = output.decision.eligible && output.decision.target == "app-prod"
    error_message = "Unexpected decision for production."
  }
}

run "development" {
  command = plan
  variables {
    environment = "dev"
    release = merge(var.release, {
      "approval_gate" : "approval-app-dev",
      "prior_approvals" : []
    })
  }
  assert {
    condition     = output.decision.eligible && output.decision.target == "app-dev"
    error_message = "Unexpected decision for development."
  }
}

run "uat" {
  command = plan
  variables {
    environment = "uat"
    release = merge(var.release, {
      "approval_gate" : "approval-app-uat",
      "prior_approvals" : [
        {
          "stage" : "dev",
          "revision" : "1111111111111111111111111111111111111111"
        }
      ]
    })
  }
  assert {
    condition     = output.decision.eligible && output.decision.target == "app-uat"
    error_message = "Unexpected decision for uat."
  }
}

run "missing_uat" {
  command = plan
  variables {
    environment = "prod"
    release = merge(var.release, {
      "prior_approvals" : [
        {
          "stage" : "dev",
          "revision" : "1111111111111111111111111111111111111111"
        }
      ]
    })
  }
  assert {
    condition     = !output.decision.eligible && join(",", output.decision.blocked_by) == "history"
    error_message = "Unexpected decision for missing_uat."
  }
}

run "wrong_order" {
  command = plan
  variables {
    environment = "prod"
    release = merge(var.release, {
      "prior_approvals" : [
        {
          "stage" : "uat",
          "revision" : "1111111111111111111111111111111111111111"
        },
        {
          "stage" : "dev",
          "revision" : "1111111111111111111111111111111111111111"
        }
      ]
    })
  }
  assert {
    condition     = !output.decision.eligible && join(",", output.decision.blocked_by) == "history"
    error_message = "Unexpected decision for wrong_order."
  }
}

run "stale_revision" {
  command = plan
  variables {
    environment = "prod"
    release = merge(var.release, {
      "prior_approvals" : [
        {
          "stage" : "dev",
          "revision" : "2222222222222222222222222222222222222222"
        },
        {
          "stage" : "uat",
          "revision" : "1111111111111111111111111111111111111111"
        }
      ]
    })
  }
  assert {
    condition     = !output.decision.eligible && join(",", output.decision.blocked_by) == "history"
    error_message = "Unexpected decision for stale_revision."
  }
}

run "self_review" {
  command = plan
  variables {
    environment = "prod"
    release = merge(var.release, {
      "reviewer" : " BUILDER "
    })
  }
  assert {
    condition     = !output.decision.eligible && join(",", output.decision.blocked_by) == "reviewer"
    error_message = "Unexpected decision for self_review."
  }
}

run "wrong_gate" {
  command = plan
  variables {
    environment = "prod"
    release = merge(var.release, {
      "approval_gate" : "approval-app-uat"
    })
  }
  assert {
    condition     = !output.decision.eligible && join(",", output.decision.blocked_by) == "environment"
    error_message = "Unexpected decision for wrong_gate."
  }
}

run "changed_plan" {
  command = plan
  variables {
    environment = "prod"
    release = merge(var.release, {
      "candidate_digest" : "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    })
  }
  assert {
    condition     = !output.decision.eligible && join(",", output.decision.blocked_by) == "plan"
    error_message = "Unexpected decision for changed_plan."
  }
}

run "failed_checks" {
  command = plan
  variables {
    environment = "prod"
    release = merge(var.release, {
      "checks_passed" : false
    })
  }
  assert {
    condition     = !output.decision.eligible && join(",", output.decision.blocked_by) == "checks"
    error_message = "Unexpected decision for failed_checks."
  }
}

run "feature_branch" {
  command = plan
  variables {
    environment = "prod"
    release = merge(var.release, {
      "branch" : "feature"
    })
  }
  assert {
    condition     = !output.decision.eligible && join(",", output.decision.blocked_by) == "branch"
    error_message = "Unexpected decision for feature_branch."
  }
}

run "blank_reviewer" {
  command = plan
  variables {
    environment = "prod"
    release = merge(var.release, {
      "reviewer" : " "
    })
  }
  expect_failures = [var.release]
}

run "malformed_digest" {
  command = plan
  variables {
    environment = "prod"
    release = merge(var.release, {
      "approved_digest" : "short"
    })
  }
  expect_failures = [var.release]
}
