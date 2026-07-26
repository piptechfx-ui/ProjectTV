output "vm_name" {
  description = "GCE instance name"
  value       = google_compute_instance.tradingtv.name
}

output "public_ip" {
  description = "Static external IPv4 of the VM — point your DNS A record here"
  value       = google_compute_address.tradingtv.address
}

output "ssh_command" {
  description = "SSH via GCP IAP (recommended — no open SSH port on the internet)"
  value       = "gcloud compute ssh ${google_compute_instance.tradingtv.name} --zone=${var.zone} --tunnel-through-iap"
}

output "http_url" {
  description = "Plain-HTTP URL before you set up Let's Encrypt"
  value       = "http://${google_compute_address.tradingtv.address}/"
}

output "health_check_url" {
  description = "Backend health endpoint"
  value       = "http://${google_compute_address.tradingtv.address}/api/health"
}
