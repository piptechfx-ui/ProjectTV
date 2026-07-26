/**
 * TradingTV — 1-click Google Cloud deployment
 *
 * Creates a single GCE VM with:
 *   - Ubuntu 24.04 LTS (x86_64 e2-medium by default, swap to t2a-standard for ARM Ampere)
 *   - Boot disk: 200 GB balanced SSD (enough for Chrome profile + stream logs)
 *   - Static public IP
 *   - VPC firewall tags for HTTP/HTTPS/SSH (paired with google/firewall.sh on-host UFW)
 *   - Startup script that clones repo, runs install.sh + setup.sh
 *
 * Usage:
 *   gcloud auth application-default login
 *   terraform init
 *   cp terraform.tfvars.example terraform.tfvars   # fill in your project + channel list
 *   terraform apply
 */

terraform {
  required_version = ">= 1.5"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.40"
    }
  }
}

provider "google" {
  project = var.gcp_project_id
  region  = var.region
}

data "google_compute_image" "ubuntu" {
  family  = "ubuntu-2404-lts-${var.machine_arch == "x86_64" ? "amd64" : "arm64"}"
  project = "ubuntu-os-cloud"
}

resource "google_compute_address" "tradingtv" {
  name         = "tradingtv-${var.channel_list[0]}-ip"
  address_type = "EXTERNAL"
  region       = var.region
}

resource "google_compute_firewall" "allow_ssh_iap" {
  name    = "tradingtv-allow-ssh-iap"
  network = "default"
  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["tradingtv"]
  priority      = 1000
  description   = "Allow SSH from GCP IAP tunnel only (no public SSH on the internet)"
}

resource "google_compute_firewall" "allow_http" {
  name    = "tradingtv-allow-http"
  network = "default"
  allow {
    protocol = "tcp"
    ports    = ["80"]
  }
  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["http-server", "tradingtv"]
  priority      = 1010
}

resource "google_compute_firewall" "allow_https" {
  name    = "tradingtv-allow-https"
  network = "default"
  allow {
    protocol = "tcp"
    ports    = ["443"]
  }
  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["https-server", "tradingtv"]
  priority      = 1015
}

locals {
  channels = join(" ", var.channel_list)
  startup_script = templatefile("${path.module}/startup-script.tpl", {
    repo_url      = var.repo_url
    channels      = local.channels
    production_env = var.production_env_b64 != "" ? base64decode(var.production_env_b64) : ""
  })
}

resource "google_compute_instance" "tradingtv" {
  name         = "tradingtv-${var.channel_list[0]}"
  machine_type = var.machine_type
  zone         = var.zone
  tags         = ["http-server", "https-server", "tradingtv"]

  boot_disk {
    auto_delete = true
    initialize_params {
      image = data.google_compute_image.ubuntu.self_link
      size  = var.boot_disk_size_gb
      type  = "pd-balanced"
    }
  }

  network_interface {
    network = "default"
    access_config {
      nat_ip = google_compute_address.tradingtv.address
    }
  }

  # T2A (Ampere ARM) requires shielded + no legacy BIOS
  dynamic "shielded_instance_config" {
    for_each = var.machine_arch == "arm64" ? [1] : []
    content {
      enable_secure_boot          = false
      enable_vtpm                 = true
      enable_integrity_monitoring = true
    }
  }

  scheduling {
    automatic_restart   = true
    on_host_maintenance = "MIGRATE"
    preemptible         = false
  }

  service_account {
    email  = var.service_account_email != "" ? var.service_account_email : null
    scopes = ["cloud-platform"]
  }

  metadata_startup_script = local.startup_script

  metadata = {
    channels    = local.channels
    repo        = var.repo_url
    enable-oslogin = "TRUE"
  }

  # Required to not re-create VM when env file changes between runs
  lifecycle {
    ignore_changes = [metadata_startup_script, metadata]
  }
}

resource "google_compute_project_metadata_item" "oslogin" {
  key   = "enable-oslogin"
  value = "TRUE"
}
