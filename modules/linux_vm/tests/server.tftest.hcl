mock_provider "azurerm" {}
variables {
  request = {
    workload       = "reports"
    environment    = "dev"
    location       = "eastus2"
    resource_group = "rg-lab"
    subnet_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-lab/providers/Microsoft.Network/virtualNetworks/vnet/subnets/app"
    nsg_id         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-lab/providers/Microsoft.Network/networkSecurityGroups/app"
    owner          = "platform"
    ssh_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCsAncZmf0K7tq2Qy8JEE6mBYXup85FlTkBLQ9zcr4N4IjmH+mbrPtcQ/heQg2yFDaR+xms5D23lodj7/GsX4yLMEQOp69YWTyUkHCqdIdTmDlGnOlt+GRLqmi/Kkfv9Dpw8MhJ4XrsH7Kvq4zjSi1Hi3LEO63TadshAq2npKekx8TaVcKmCRrgemJIMctKlaVUv84+rbmRmUgIk0uHVVTinM+rCo9OIyhAzVNUUNMjJVSJAgQF43YqX8wlDNE7PdNXNsyRuPqEkrsFOb7lTaUQ0Zp+PQqPkeQsBZZpy2yVQqa4H9wSXLoIlT+fksazjiEhOdM1Kjm+zrE0OYHJhuT1 synthetic-test-only"
  }
}
run "reporting_baseline" {
  command = plan
  assert {
    condition     = azurerm_linux_virtual_machine.server.name == "reports-dev-01" && azurerm_linux_virtual_machine.server.size == "Standard_B2s"
    error_message = "Reporting profile drift."
  }
  assert {
    condition     = azurerm_linux_virtual_machine.server.disable_password_authentication && azurerm_linux_virtual_machine.server.secure_boot_enabled && azurerm_linux_virtual_machine.server.vtpm_enabled && azurerm_linux_virtual_machine.server.identity[0].type == "UserAssigned"
    error_message = "Missing identity or boot control."
  }
  assert {
    condition     = azurerm_network_interface.server.ip_configuration[0].public_ip_address_id == null && azurerm_network_interface_security_group_association.server.network_security_group_id == var.request.nsg_id
    error_message = "Expected private networking with the requested security group."
  }
}
run "uat_batch" {
  command = plan
  variables { request = merge(var.request, { environment = "uat", workload = "batch" }) }
  assert {
    condition     = azurerm_linux_virtual_machine.server.size == "Standard_D4s_v5" && azurerm_linux_virtual_machine.server.name == "batch-uat-01"
    error_message = "Wrong batch profile."
  }
}
run "production_tags" {
  command = plan
  variables { request = merge(var.request, { environment = "prod" }) }
  assert {
    condition     = azurerm_linux_virtual_machine.server.tags["Environment"] == "prod" && azurerm_linux_virtual_machine.server.tags["Owner"] == "platform"
    error_message = "Missing production attribution."
  }
}
run "unknown_environment" {
  command = plan
  variables { request = merge(var.request, { environment = "qa" }) }
  expect_failures = [var.request]
}
run "unknown_profile" {
  command = plan
  variables { request = merge(var.request, { workload = "unmanaged" }) }
  expect_failures = [var.request]
}
run "empty_owner" {
  command = plan
  variables { request = merge(var.request, { owner = "" }) }
  expect_failures = [var.request]
}
run "missing_key" {
  command = plan
  variables { request = merge(var.request, { ssh_public_key = "" }) }
  expect_failures = [var.request]
}
run "missing_nsg" {
  command = plan
  variables { request = merge(var.request, { nsg_id = "" }) }
  expect_failures = [var.request]
}
