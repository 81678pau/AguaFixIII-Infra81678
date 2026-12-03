mock_provider "aws" {
  override_during = plan
}
override_resource {
  target          = aws_s3_bucket.images
  override_during = plan
  values          = { id = "fixture-private-bucket", arn = "arn:aws:s3:::fixture-private-bucket" }
}
variables {
  docker_user         = "example"
  ssh_public_key_path = "tests/fixture.pub"
  noip_username       = "fixture"
  noip_password       = "fixture"
  noip_hostname       = "fixture.ddns.net"
  db_password         = "fixture-password-123456"
  jwt_secret          = "fixture-jwt-secret-at-least-32-characters"
  mailer_user         = "fixture@example.com"
  crew_email          = "crew@example.com"
  mailer_token        = "fixture"
}
run "bootstrap" {
  command = plan
  assert {
    condition     = length(local.cloud_init) <= 16384
    error_message = "user_data excede el límite de 16 KB de EC2."
  }
  assert {
    condition     = length(local.files) == 10
    error_message = "Faltan archivos de arranque."
  }
  assert {
    condition     = strcontains(local.cloud_init, "#cloud-config")
    error_message = "cloud-init no tiene encabezado."
  }
  assert {
    condition     = alltrue([for f in local.files : f.permissions == "0600" if endswith(f.path, ".env") || endswith(f.path, "noip.json")])
    error_message = "Los archivos con secretos deben ser privados."
  }
  assert {
    condition     = alltrue([for f in yamldecode(trimprefix(local.cloud_init, "#cloud-config\n")).write_files : !strcontains(base64decode(f.content), "\r")])
    error_message = "Los archivos Linux de cloud-init deben usar finales LF."
  }
}
