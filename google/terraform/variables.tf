variable "gcp_project_id" {
  description = "Google Cloud Project ID (e.g. my-tradingtv-123456)"
  type        = string
}

variable "region" {
  description = "GCP region (e.g. us-central1)"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "GCP zone (e.g. us-central1-a)"
  type        = string
  default     = "us-central1-a"
}

variable "machine_type" {
  description = "e2-medium is Always-Free eligible for 1 month. For 24/7 multi-channel, use e2-standard-4 or t2a-standard-4 (Ampere ARM). Google Cloud Free Tier covers e2-micro single-channel reasonably well."
  type        = string
  default     = "e2-medium"
  validation {
    condition     = contains(["e2-micro", "e2-small", "e2-medium", "e2-standard-2", "e2-standard-4", "c3-standard-4", "t2a-standard-1", "t2a-standard-2", "t2a-standard-4"], var.machine_type)
    error_message = "Pick a valid GCE machine type from the supported list."
  }
}

variable "machine_arch" {
  description = "Machine CPU architecture — must match machine_type family. t2a-* = arm64, all others x86_64."
  type        = string
  default     = "x86_64"
  validation {
    condition     = contains(["x86_64", "arm64"], var.machine_arch)
    error_message = "Use x86_64 or arm64."
  }
}

variable "boot_disk_size_gb" {
  description = "Balanced SSD boot disk size in GB. 100 GB min; 200+ recommended for multi-channel logs + caches."
  type        = number
  default     = 200
}

variable "channel_list" {
  description = "Which channel systemd services to auto-start on boot (gold, nasdaq, forex, btc)."
  type        = list(string)
  default     = ["gold"]
}

variable "repo_url" {
  description = "Git URL to clone on the VM."
  type        = string
  default     = "https://github.com/piptechfx-ui/ProjectTV.git"
}

variable "service_account_email" {
  description = "Optional SA email. Leave empty for Compute Engine default SA."
  type        = string
  default     = ""
}

variable "production_env_b64" {
  description = "Optional base64-encoded .env file contents injected into the VM on boot. `cat .env | base64 -w0 > /tmp/env.b64`"
  type        = string
  default     = ""
  sensitive   = true
}
