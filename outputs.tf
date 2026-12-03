output "ip" { value = aws_instance.api.public_ip }
output "api_url" {
  value     = "http://${var.noip_hostname}/"
  sensitive = true
}
output "front_url" {
  value     = "http://${var.noip_hostname}/app/"
  sensitive = true
}
output "ssh" { value = "ssh -i ${var.ssh_private_key_path} ubuntu@${aws_instance.api.public_ip}" }
output "bucket" { value = aws_s3_bucket.images.id }
