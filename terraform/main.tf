# --- Входящие переменные (берутся из credentials.auto.tfvars) ---
variable "proxmox_api_url" {
  type = string
}
variable "proxmox_api_token" {
  type      = string
  sensitive = true
}
variable "ssh_public_key" {
  type = string
}

# --- Описание Виртуальной Машины ---
resource "proxmox_virtual_environment_vm" "ethereum_node" {
  name      = "eth-node-01" # Имя ВМ в списке Proxmox
  node_name = "serv1"       # Имя вашей физической ноды
  vm_id     = 200           # ID новой ВМ 
  # Клонирование из шаблона
  clone {
    vm_id = 9000
  }

  # Включение QEMU Agent (важно для получения IP-адреса)
  agent {
    enabled = true
  }

  # Настройки процессора (пробрасываем инструкции хоста для быстродействия)
  cpu {
    cores = 4
    type  = "host"
  }

  # Оперативная память (8 ГБ)
  memory {
    dedicated = 8192
  }

  # Настройки диска
  disk {
    datastore_id = "local-lvm"
    interface    = "scsi0"
    size         = 100         # Расширяем диск шаблона до 100 ГБ
    file_format  = "raw"
  }

  # Сеть
  network_device {
    bridge = "vmbr0"
  }

  initialization {
    # Указываем DNS явно (Яндекс или Google), чтобы не зависеть от роутера
    dns {
      servers = ["77.88.8.8", "8.8.8.8"]
    }
    
    ip_config {
      ipv4 {
        # CIDR формат: IP адрес / маска подсети
        address = "192.168.0.28/24"
        # Явно указываем шлюз, в сети может находиться резервный шлюз
        gateway = "192.168.0.1"
      }
    }

    user_account {
      username = "devops"
      keys     = [var.ssh_public_key]
    }
  }
}

# --- Вывод IP адреса после создания ---
output "vm_ip_address" {
  value = proxmox_virtual_environment_vm.ethereum_node.ipv4_addresses[1][0]
  description = "IP адрес созданной ноды. Подключайтесь: ssh devops@ЭТОТ_IP"
}