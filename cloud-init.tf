locals {
  api_environment = {
    DB_HOST        = "postgres"
    DB_PORT        = "5432"
    DB_NAME        = "aguafix"
    DB_USER        = "aguafix"
    DB_PASSWORD    = var.db_password
    JWT_SECRET     = var.jwt_secret
    PORT           = "3000"
    AWS_BUCKET     = aws_s3_bucket.images.id
    AWS_REGION     = var.aws_region
    MAILER_SERVICE = "gmail"
    MAILER_USER    = var.mailer_user
    MAILER_TOKEN   = var.mailer_token
    CREW_EMAIL     = var.crew_email
    PUBLIC_API_URL = "http://${var.noip_hostname}"
  }
  files = [
    {
      path        = "/opt/aguafix/api.env"
      permissions = "0600"
      content     = join("\n", [for k, v in local.api_environment : "${k}=${v}"])
    },
    {
      path        = "/opt/aguafix/postgres.env"
      permissions = "0600"
      content     = "POSTGRES_DB=aguafix\nPOSTGRES_USER=aguafix\nPOSTGRES_PASSWORD=${var.db_password}\n"
    },
    {
      path        = "/opt/aguafix/compose.yaml"
      permissions = "0644"
      content = templatefile("${path.module}/compose.yaml.tftpl", {
        api_image   = "${var.docker_user}/aguafix-iii-api:latest"
        front_image = "${var.docker_user}/aguafix-iii-front:latest"
      })
    },
    {
      path        = "/opt/aguafix/noip.json"
      permissions = "0600"
      content     = jsonencode({ username = var.noip_username, password = var.noip_password, hostname = var.noip_hostname, contact = var.mailer_user })
    },
    {
      path        = "/opt/aguafix/noip-update.py"
      permissions = "0700"
      content     = file("${path.module}/noip-update.py")
    },
    {
      path        = "/opt/aguafix/deploy-api.sh"
      permissions = "0700"
      content     = file("${path.module}/deploy-api.sh")
    },
    {
      path        = "/opt/aguafix/deploy-front.sh"
      permissions = "0700"
      content     = file("${path.module}/deploy-front.sh")
    },
    {
      path        = "/etc/systemd/system/aguafix.service"
      permissions = "0644"
      content     = <<-UNIT
        [Unit]
        Description=AguaFix production compose
        Requires=docker.service
        After=docker.service network-online.target
        Wants=network-online.target
        [Service]
        Type=oneshot
        RemainAfterExit=yes
        WorkingDirectory=/opt/aguafix
        ExecStartPre=/usr/bin/docker compose pull
        ExecStart=/usr/bin/docker compose up -d --wait --wait-timeout 240
        ExecStop=/usr/bin/docker compose stop
        TimeoutStartSec=900
        [Install]
        WantedBy=multi-user.target
      UNIT
    },
    {
      path        = "/etc/systemd/system/aguafix-noip.service"
      permissions = "0644"
      content     = <<-UNIT
        [Unit]
        Description=Update No-IP from EC2 public IP
        After=network-online.target
        Wants=network-online.target
        [Service]
        Type=oneshot
        ExecStart=/usr/bin/python3 /opt/aguafix/noip-update.py
      UNIT
    },
    {
      path        = "/etc/systemd/system/aguafix-noip.timer"
      permissions = "0644"
      content     = <<-UNIT
        [Unit]
        Description=Check No-IP IP after boot and periodically
        [Timer]
        OnBootSec=1min
        OnUnitActiveSec=5min
        [Install]
        WantedBy=timers.target
      UNIT
    }
  ]
  cloud_init = "#cloud-config\n${yamlencode({
    package_update = true
    packages       = ["docker.io", "docker-compose-v2", "python3", "curl"]
    write_files    = [for f in local.files : merge(f, { owner = "root:root", content = base64encode(replace(f.content, "\r\n", "\n")), encoding = "b64" })]
    runcmd = [
      ["systemctl", "enable", "--now", "docker"],
      ["systemctl", "daemon-reload"],
      ["systemctl", "enable", "--now", "aguafix-noip.timer"],
      ["systemctl", "start", "aguafix-noip.service"],
      ["systemctl", "enable", "--now", "aguafix.service"]
    ]
  })}"
}
