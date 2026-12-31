# Existing landing zone supplies the subnet and security group.
variable "request" {
  type = object({
    workload       = string
    environment    = string
    location       = string
    resource_group = string
    subnet_id      = string
    nsg_id         = string
    owner          = string
    ssh_public_key = string
  })
  nullable = false
  validation {
    condition     = contains(["dev", "uat", "prod"], var.request.environment)
    error_message = "Choose dev, uat or prod."
  }
  validation {
    condition     = contains(["reports", "batch"], var.request.workload)
    error_message = "Choose a supported server profile."
  }
  validation {
    condition     = length(trimspace(var.request.owner)) > 0 && startswith(trimspace(var.request.ssh_public_key), "ssh-rsa ")
    error_message = "Supply a service owner and an RSA public key."
  }
  validation {
    condition     = can(regex("(?i)/virtualNetworks/[^/]+/subnets/[^/]+$", var.request.subnet_id)) && can(regex("(?i)/networkSecurityGroups/[^/]+$", var.request.nsg_id))
    error_message = "Supply subnet and network security group resource IDs."
  }
}
locals {
  name  = "${var.request.workload}-${var.request.environment}-01"
  sizes = { reports = "Standard_B2s", batch = "Standard_D4s_v5" }
  tags  = { Environment = var.request.environment, Owner = var.request.owner, ManagedBy = "Terraform" }
}
resource "azurerm_user_assigned_identity" "server" {
  name                = "id-${local.name}"
  location            = var.request.location
  resource_group_name = var.request.resource_group
  tags                = local.tags
}
resource "azurerm_network_interface" "server" {
  name                = "nic-${local.name}"
  location            = var.request.location
  resource_group_name = var.request.resource_group
  tags                = local.tags
  ip_configuration {
    name                          = "private"
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = var.request.subnet_id
  }
}
resource "azurerm_network_interface_security_group_association" "server" {
  network_interface_id      = azurerm_network_interface.server.id
  network_security_group_id = var.request.nsg_id
}
resource "azurerm_linux_virtual_machine" "server" {
  depends_on                      = [azurerm_network_interface_security_group_association.server]
  name                            = local.name
  location                        = var.request.location
  resource_group_name             = var.request.resource_group
  size                            = local.sizes[var.request.workload]
  network_interface_ids           = [azurerm_network_interface.server.id]
  admin_username                  = "labadmin"
  disable_password_authentication = true
  secure_boot_enabled             = true
  vtpm_enabled                    = true
  tags                            = local.tags
  admin_ssh_key {
    username   = "labadmin"
    public_key = var.request.ssh_public_key
  }
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.server.id]
  }
  os_disk {
    storage_account_type = "Premium_LRS"
    caching              = "ReadWrite"
  }
  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}
output "server_id" { value = azurerm_linux_virtual_machine.server.id }
output "principal_id" { value = azurerm_user_assigned_identity.server.principal_id }
