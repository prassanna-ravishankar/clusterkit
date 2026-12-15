resource "google_container_cluster" "primary" {
  name     = var.cluster_name
  location = var.region

  # Enable Autopilot mode - Google manages all infrastructure automatically
  enable_autopilot   = true
  min_master_version = var.kubernetes_version

  # Release channel for automatic updates
  release_channel {
    channel = "REGULAR"
  }

  # Automatic upgrades (control plane and nodes) only inside this window.
  # GKE needs at least 48 h of availability per 92-day rolling window, in
  # stretches of 4 h or more. Repairs and emergency upgrades ignore it.
  dynamic "maintenance_policy" {
    for_each = var.maintenance_window == null ? [] : [var.maintenance_window]
    content {
      recurring_window {
        start_time = maintenance_policy.value.start_time
        end_time   = maintenance_policy.value.end_time
        recurrence = maintenance_policy.value.recurrence
      }
    }
  }

  # Network configuration (use default VPC for simplicity)
  network    = "default"
  subnetwork = "default"

  # IP allocation for pods and services (empty = auto-assign)
  ip_allocation_policy {
    cluster_ipv4_cidr_block  = ""
    services_ipv4_cidr_block = ""
  }

  # Restrict API server access to authorized networks
  dynamic "master_authorized_networks_config" {
    for_each = length(var.master_authorized_networks) > 0 ? [1] : []
    content {
      dynamic "cidr_blocks" {
        for_each = var.master_authorized_networks
        content {
          cidr_block   = cidr_blocks.value.cidr
          display_name = cidr_blocks.value.name
        }
      }
    }
  }

  # Deletion protection
  deletion_protection = var.deletion_protection

  # Labels for organization
  resource_labels = {
    environment = var.environment
    managed-by  = "terraform"
    project     = "clusterkit"
  }

  # Logging configuration (optimized for cost)
  logging_config {
    enable_components = var.enable_workload_logging ? ["SYSTEM_COMPONENTS", "WORKLOADS"] : ["SYSTEM_COMPONENTS"]
  }

  # Monitoring configuration (optimized for cost)
  monitoring_config {
    enable_components = var.monitoring_components

    # Note: Managed Prometheus cannot be disabled in Autopilot clusters (GKE 1.25+)
    # It is automatically enabled and managed by Google
  }

  # Note: The following are automatically configured in Autopilot mode:
  # - Shielded Nodes (enabled by default)
  # - Workload Identity (auto-configured)
  # - Binary Authorization (configurable via GCP console if needed)
  # - Node auto-provisioning, scaling, and repair
  # - Security patches and upgrades
  # Note: Spot Pods can be used for cost savings (~60-91% off) by adding
  # nodeSelector: cloud.google.com/gke-spot: "true" to workload manifests
}
