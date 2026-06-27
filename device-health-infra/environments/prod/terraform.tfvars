# environments/prod/terraform.tfvars
# ─────────────────────────────────────────────────────────────────────────────
# Prod: maximum resilience. Changes here require PR approval + manual
# confirmation in the GitHub Actions workflow.
# Cost estimate: ~$90-130/month (3x ACI + GRS storage + Log Analytics)
# ─────────────────────────────────────────────────────────────────────────────

environment              = "prod"
location                 = "eastus"
replica_count            = 3
cpu_cores                = 2.0
memory_gb                = 2.0
storage_replication_type = "GRS"

container_image = "ghcr.io/megke/device-health-api:latest"

container_env_vars = {
  CPU_WARN_THRESHOLD  = "70"    # alert earlier in prod to give ops time to react
  MEM_WARN_THRESHOLD  = "75"
  DISK_WARN_THRESHOLD = "80"
}

tags = {
  owner       = "meghna-keshri"
  cost-centre = "engineering-prod"
  criticality = "high"
}
