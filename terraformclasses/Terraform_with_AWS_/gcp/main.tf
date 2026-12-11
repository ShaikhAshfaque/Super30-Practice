terraform {
  required_providers {
    google = {
      source = "hashicorp/google"
      version = "~> 7.0"
    }
  }
}
variable "project_id" {
  type = string
  description = "Google Cloud project ID"
}
provider "google" {
  project = var.project_id
  region = "asia-south1"
  zone = "asia-south1-a"
}
resource "google_compute_network" "demo" {
  name = "fastapi-network"
  auto_create_subnetworks = false
}
resource "google_compute_subnetwork" "demo" {
  name = "fastapi-subnet"
  ip_cidr_range = "10.0.1.0/24"
  region = "asia-south1"
  network = google_compute_network.demo.id
}
resource "google_compute_firewall" "fastapi" {
  name = "allow-fastapi"
  network = google_compute_network.demo.name
  allow {
    protocol = "tcp"
    ports = ["8000"]
  }
  source_ranges = ["0.0.0.0/0"]
  target_tags = ["fastapi"]
}
resource "google_compute_instance" "fastapi" {
  name = "fastapi-vm"
  machine_type = "e2-micro"
  tags = ["fastapi"]
  boot_disk {
    auto_delete = true
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size = 10
      type = "pd-standard"
    }
  }
  network_interface {
    subnetwork = google_compute_subnetwork.demo.id
    access_config {}
  }
  metadata_startup_script = local.startup
}

locals {
  startup = templatefile("${path.module}/../app/startup.sh", {
    app_code = file("${path.module}/../app/main.py")
    requirements = file("${path.module}/../app/requirements.txt")
  })
}
output "public_ip" {
  value = google_compute_instance.fastapi.network_interface[0].access_config[0].nat_ip
}
output "api_url" {
  value = "http://${google_compute_instance.fastapi.network_interface[0].access_config[0].nat_ip}:8000"
}
output "swagger_url" {
  value = "http://${google_compute_instance.fastapi.network_interface[0].access_config[0].nat_ip}:8000/docs"
}
