variable "api_url" {
  description = "Datadog API URL for your site (US1 default)"
  type        = string
  default     = "https://api.datadoghq.com/"
}

variable "env" {
  description = "Environment tag the monitors scope to"
  type        = string
  default     = "lab"
}

variable "slack_channel" {
  description = "Slack channel name from the Datadog Slack integration"
  type        = string
  default     = "sre-alerts"
}

variable "runbook_base_url" {
  description = "Where runbooks live (links appear in alerts)"
  type        = string
  default     = "https://github.com/YOUR-USER/sre-playbook/blob/main/runbooks"
}

variable "notify" {
  description = "Datadog notification handle, e.g. @slack-channel or @you@example.com"
  type        = string
  default     = "@slack-sre-alerts"
}
