# environments/dev/terraform.tfvars
# ─────────────────────────────────────────────────────────────────────────────
# Dev: minimal resources, no HA, fastest iteration.
# Cost estimate: ~$15-25/month (1x ACI + LRS storage)
# ─────────────────────────────────────────────────────────────────────────────

environment              = "dev"
location                 = "eastus"
replica_count            = 1
cpu_cores                = 0.5
memory_gb                = 0.5
storage_replication_type = "LRS"

container_image = "ghcr.io/megke/device-health-api:latest"

container_env_vars = {
  CPU_WARN_THRESHOLD  = "80"
  MEM_WARN_THRESHOLD  = "85"
  DISK_WARN_THRESHOLD = "90"
}

tags = {
  owner      = "meghna-keshri"
  cost-centre = "engineering-dev"
}
