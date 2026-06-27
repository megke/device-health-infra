# Storage account name: 3-24 chars, lowercase alphanumeric only, globally unique.
# We use a random suffix to avoid collisions across deployments.
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

resource "azurerm_storage_account" "main" {
  # "devh" = device-health, env prefix, random suffix → ≤ 24 chars
  name                     = "devh${var.environment}${random_string.suffix.result}"
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = var.replication_type
  min_tls_version          = "TLS1_2"

  # Disable public blob access — containers must use SAS tokens or
  # Azure AD authentication. No anonymous reads.
  allow_nested_items_to_be_public = false

  blob_properties {
    # Soft delete: blobs recoverable for N days after deletion
    delete_retention_policy {
      days = var.environment == "prod" ? 30 : 7
    }

    # Container-level soft delete
    container_delete_retention_policy {
      days = var.environment == "prod" ? 30 : 7
    }

    # Versioning keeps previous blob versions (important for logs/artefacts)
    versioning_enabled = var.environment == "prod" ? true : false
  }

  tags = var.tags
}

# ── Blob containers ───────────────────────────────────────────────────────────

# Stores exported Prometheus metrics snapshots
resource "azurerm_storage_container" "metrics_export" {
  name                  = "metrics-export"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

# Stores application deployment artefacts (e.g. config snapshots)
resource "azurerm_storage_container" "artefacts" {
  name                  = "artefacts"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

# ── Lifecycle management policy ───────────────────────────────────────────────
# Automatically tier blobs to cool/archive storage and delete after retention
# period — keeps cost under control without manual housekeeping.
resource "azurerm_storage_management_policy" "lifecycle" {
  storage_account_id = azurerm_storage_account.main.id

  rule {
    name    = "metrics-export-lifecycle"
    enabled = true

    filters {
      blob_types   = ["blockBlob"]
      prefix_match = ["metrics-export/"]
    }

    actions {
      base_blob {
        # Move to cool tier after 30 days
        tier_to_cool_after_days_since_modification_greater_than = 30
        # Move to archive tier after 90 days
        tier_to_archive_after_days_since_modification_greater_than = 90
        # Delete after 365 days
        delete_after_days_since_modification_greater_than = 365
      }
      # Clean up old soft-deleted blobs automatically
      snapshot {
        delete_after_days_since_creation_greater_than = 30
      }
    }
  }
}
