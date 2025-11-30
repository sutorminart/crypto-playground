terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "0.66.1"
    }
  }
}

provider "proxmox" {
  endpoint = var.proxmox_api_url
  api_token = var.proxmox_api_token
  
  # Игнорируем ошибку самоподписанного сертификата Proxmox
  insecure = true

  ssh {
    agent = true
  }
}