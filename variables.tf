variable "aws_region" {
  type    = string
  default = "us-east-1"
}
variable "project" {
  type    = string
  default = "aguafix-iii"
}
variable "instance_type" {
  type    = string
  default = "t3.small"
}
variable "docker_user" {
  type = string
}
variable "ssh_public_key_path" {
  type = string
}
variable "ssh_private_key_path" {
  type    = string
  default = "~/.ssh/aguafix-iii"
}
variable "ssh_cidr" {
  type    = string
  default = "0.0.0.0/0"
}
variable "noip_username" {
  validation {
    condition     = length(trimspace(var.noip_username)) > 0
    error_message = "Completa noip_username en tu terraform.tfvars privado."
  }
  type      = string
  sensitive = true
}
variable "noip_password" {
  validation {
    condition     = length(trimspace(var.noip_password)) > 0
    error_message = "Completa noip_password en tu terraform.tfvars privado."
  }
  type      = string
  sensitive = true
}
variable "noip_hostname" {
  type      = string
  sensitive = true
}
variable "db_password" {
  validation {
    condition     = length(regexall("[\\r\\n]", var.db_password)) == 0
    error_message = "El valor debe estar en una sola línea."
  }
  type      = string
  sensitive = true
  validation {
    condition     = length(var.db_password) >= 16
    error_message = "Usa una contraseÃ±a de BD de al menos 16 caracteres."
  }
}
variable "jwt_secret" {
  validation {
    condition     = length(regexall("[\\r\\n]", var.jwt_secret)) == 0
    error_message = "El valor debe estar en una sola línea."
  }
  type      = string
  sensitive = true
  validation {
    condition     = length(var.jwt_secret) >= 32
    error_message = "JWT_SECRET requiere al menos 32 caracteres."
  }
}
variable "mailer_user" {
  validation {
    condition     = can(regex("^[^@ \\r\\n]+@[^@ \\r\\n]+[.][^@ \\r\\n]+$", var.mailer_user))
    error_message = "Configura un correo válido en mailer_user."
  }
  validation {
    condition     = length(regexall("[\\r\\n]", var.mailer_user)) == 0
    error_message = "El valor debe estar en una sola línea."
  }
  type      = string
  sensitive = true
}
variable "mailer_token" {
  validation {
    condition     = length(trimspace(var.mailer_token)) > 0
    error_message = "Completa mailer_token en tu terraform.tfvars privado."
  }
  validation {
    condition     = length(regexall("[\\r\\n]", var.mailer_token)) == 0
    error_message = "El valor debe estar en una sola línea."
  }
  type      = string
  sensitive = true
}
variable "allow_destroy_bucket" {
  type    = bool
  default = false
}

variable "crew_email" {
  validation {
    condition     = can(regex("^[^@ \\r\\n]+@[^@ \\r\\n]+[.][^@ \\r\\n]+$", var.crew_email))
    error_message = "Configura un correo válido en crew_email."
  }
  type      = string
  sensitive = true
}
