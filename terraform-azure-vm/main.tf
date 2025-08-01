provider "azurerm" {
  features {}
  subscription_id = "66c332af-2509-4102-bf50-5e70881f3b38"
}

resource "azurerm_resource_group" "project" {
  name     = "free-vm-rg"
  location = "East US"
}

resource "azurerm_virtual_network" "project" {
  name                = "vnet-free"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name
}

resource "azurerm_subnet" "project" {
  name                 = "subnet-free"
  resource_group_name  = azurerm_resource_group.project.name
  virtual_network_name = azurerm_virtual_network.project.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_public_ip" "project" {
  name                = "publicip-free"
  location            = "eastus"
  resource_group_name = "free-vm-rg"
  allocation_method   = "Static"
  sku                 = "Standard"
  sku_tier            = "Regional"
  ip_version          = "IPv4"
  idle_timeout_in_minutes = 4
  ddos_protection_mode    = "VirtualNetworkInherited"
}

resource "azurerm_network_interface" "project" {
  name                = "nic-free"
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.project.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.project.id
  }
}

resource "azurerm_linux_virtual_machine" "project" {
  name                = "free-linux-vm"
  resource_group_name = azurerm_resource_group.project.name
  location            = azurerm_resource_group.project.location
  size                = "Standard_B1s"
  admin_username      = "azureuser"

  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.project.id,
  ]

  admin_ssh_key {
    username   = "azureuser"
    public_key = file("C:/Users/siddh/.ssh/id_rsa.pub")
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "UbuntuServer"
    sku       = "18.04-LTS"
    version   = "latest"
  }

  custom_data = base64encode(<<EOF
#cloud-config
package_update: true
packages:
  - openssh-server
runcmd:
  - systemctl enable ssh
  - systemctl start ssh
EOF
  )
}

resource "azurerm_network_security_group" "project" {
  name                = "nsg-free"
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name

  security_rule {
    name                       = "AllowSSH"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_interface_security_group_association" "project" {
  network_interface_id      = azurerm_network_interface.project.id
  network_security_group_id = azurerm_network_security_group.project.id
}