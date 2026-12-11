terraform {
  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}
provider "azurerm" {
  features {}
}
resource "azurerm_resource_group" "demo" {
  name = "fastapi-resource-group"
  location = "Central India"
}
resource "azurerm_virtual_network" "demo" {
  name = "fastapi-vnet"
  address_space = ["10.0.0.0/16"]
  location = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
}
resource "azurerm_subnet" "demo" {
  name = "fastapi-subnet"
  resource_group_name = azurerm_resource_group.demo.name
  virtual_network_name = azurerm_virtual_network.demo.name
  address_prefixes = ["10.0.1.0/24"]
}
resource "azurerm_public_ip" "demo" {
  name = "fastapi-public-ip"
  resource_group_name = azurerm_resource_group.demo.name
  location = azurerm_resource_group.demo.location
  allocation_method = "Static"
  sku = "Standard"
}
resource "azurerm_network_security_group" "demo" {
  name = "fastapi-nsg"
  location = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
  security_rule {
    name = "Allow-FastAPI"
    priority = 100
    direction = "Inbound"
    access = "Allow"
    protocol = "Tcp"
    source_port_range = "*"
    destination_port_range = "8000"
    source_address_prefix = "*"
    destination_address_prefix = "*"
  }
}
resource "azurerm_network_interface" "demo" {
  name = "fastapi-nic"
  location = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
  ip_configuration {
    name = "internal"
    subnet_id = azurerm_subnet.demo.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id = azurerm_public_ip.demo.id
  }
}
resource "azurerm_network_interface_security_group_association" "demo" {
  network_interface_id = azurerm_network_interface.demo.id
  network_security_group_id = azurerm_network_security_group.demo.id
}
resource "azurerm_linux_virtual_machine" "fastapi" {
  name = "fastapi-vm"
  resource_group_name = azurerm_resource_group.demo.name
  location = azurerm_resource_group.demo.location
  size = "Standard_B1s"
  admin_username = "azureuser"
  network_interface_ids = [azurerm_network_interface.demo.id]
  admin_ssh_key {
    username = "azureuser"
    public_key = file(pathexpand("~/.ssh/id_rsa.pub"))
  }
  os_disk {
    caching = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }
  source_image_reference {
    publisher = "Canonical"
    offer = "ubuntu-24_04-lts"
    sku = "server"
    version = "latest"
  }
  custom_data = base64encode(local.startup)
  depends_on = [azurerm_network_interface_security_group_association.demo]
}

locals {
  startup = templatefile("${path.module}/../app/startup.sh", {
    app_code = file("${path.module}/../app/main.py")
    requirements = file("${path.module}/../app/requirements.txt")
  })
}
output "public_ip" {
  value = azurerm_public_ip.demo.ip_address
}
output "api_url" {
  value = "http://${azurerm_public_ip.demo.ip_address}:8000"
}
output "swagger_url" {
  value = "http://${azurerm_public_ip.demo.ip_address}:8000/docs"
}
