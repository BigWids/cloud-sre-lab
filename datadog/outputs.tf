output "monitor_ids" {
  value = merge(
    { for k, m in datadog_monitor.host : k => m.id },
    { agent_down = datadog_monitor.agent_down.id }
  )
}
