terraform {
  required_version = ">= 1.6"

  required_providers {
    datadog = {
      source  = "DataDog/datadog"
      version = "~> 3.0"
    }
  }
}

# Keys come from env vars so they never land in Git:
#   export DD_API_KEY=...  DD_APP_KEY=...
provider "datadog" {
  api_url = var.api_url
}

locals {
  notify = "@slack-${var.slack_channel}"
  tags   = ["env:${var.env}", "team:sre", "managed-by:terraform"]
}

# Host-level monitors, defined once and stamped out with for_each
locals {
  host_monitors = {
    cpu_high = {
      name     = "[${var.env}] High CPU on {{host.name}}"
      query    = "avg(last_10m):avg:system.cpu.user{env:${var.env}} by {host} > 85"
      critical = 85
      warning  = 75
      what     = "CPU user time is above 85% for 10 minutes."
    }
    disk_full = {
      name     = "[${var.env}] Disk almost full on {{host.name}} {{device.name}}"
      query    = "max(last_5m):max:system.disk.in_use{env:${var.env}} by {host,device} > 0.9"
      critical = 0.9
      warning  = 0.8
      what     = "A disk is more than 90% used."
    }
    mem_low = {
      name     = "[${var.env}] Low memory on {{host.name}}"
      query    = "avg(last_10m):avg:system.mem.pct_usable{env:${var.env}} by {host} < 0.1"
      critical = 0.1
      warning  = 0.2
      what     = "Less than 10% of memory is usable."
    }
  }
}

resource "datadog_monitor" "host" {
  for_each = local.host_monitors

  name    = each.value.name
  type    = "metric alert"
  query   = each.value.query
  message = <<-EOT
    {{#is_alert}}${each.value.what}
    Runbook: ${var.runbook_base_url}/${each.key}.md{{/is_alert}}
    {{#is_recovery}}Recovered.{{/is_recovery}}
    ${local.notify}
  EOT

  monitor_thresholds {
    critical = each.value.critical
    warning  = each.value.warning
  }

  notify_no_data      = false
  require_full_window = false
  tags                = local.tags
}

# Agent heartbeat: alerts when a host stops reporting
resource "datadog_monitor" "agent_down" {
  name    = "[${var.env}] Datadog agent down on {{host.name}}"
  type    = "service check"
  query   = "\"datadog.agent.up\".over(\"env:${var.env}\").by(\"host\").last(2).count_by_status()"
  message = <<-EOT
    {{#is_alert}}Host stopped reporting. Check that it is up and the agent is running:
    sudo systemctl status datadog-agent{{/is_alert}}
    ${local.notify}
  EOT

  monitor_thresholds {
    critical = 1
    ok       = 1
  }

  notify_no_data    = true
  no_data_timeframe = 10
  tags              = local.tags
}
