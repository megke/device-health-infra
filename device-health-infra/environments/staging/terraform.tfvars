# environments/staging/terraform.tfvars
# ─────────────────────────────────────────────────────────────────────────────
# Staging: mirrors prod topology at smaller scale. Used for integration testing
# and stakeholder demos before promoting changes to prod.
# Cost estimate: ~$40-60/month (2x ACI + ZRS storage)
# ─────────────────────────────────────────────────────────────────────────────

environment              = "staging"
location                 = "eastus"
replica_count            = 2
cpu_cores                = 1.0
memory_gb                = 1.0
storage_replication_type = "ZRS"

container_image = "ghcr.io/megke/device-health-api:latest"

container_env_vars = {
  CPU_WARN_THRESHOLD  = "75"    # tighter thresholds in staging to catch issues early
  MEM_WARN_THRESHOLD  = "80"
  DISK_WARN_THRESHOLD = "85"
}

tags = {
  owner       = "meghna-keshri"
  cost-centre = "engineering-staging"
}
