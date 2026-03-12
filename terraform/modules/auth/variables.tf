variable "name_prefix" {
  type = string
}

variable "suffix" {
  type = string
}

variable "callback_urls" {
  description = "OAuth callback URLs (CloudFront URL + localhost for dev)"
  type        = list(string)
}

variable "logout_urls" {
  description = "OAuth logout redirect URLs"
  type        = list(string)
}

variable "google_client_id" {
  description = "Google OAuth client ID (leave empty to disable Google sign-in)"
  type        = string
  default     = ""
}

variable "google_client_secret" {
  description = "Google OAuth client secret"
  type        = string
  default     = ""
  sensitive   = true
}
