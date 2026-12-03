# AguaFix — Infraestructura Terraform

Crea VPC, subred pública, gateway, rutas, security group con 22/80, key pair, EC2 Ubuntu, IAM y S3 privado. EC2 instala Docker + Compose, ejecuta migraciones y levanta PostgreSQL 16, API y front. No se necesita PostGIS, Redis ni Mapbox.

## Preparación

1. Publica primero las imágenes públicas `paugonzr/aguafix-iii-api:latest` y `paugonzr/aguafix-iii-front:latest`, mediante el primer push de cada repo. Sin ellas, el bootstrap no puede descargar los contenedores.
2. Configura AWS CLI localmente (`aws configure` o perfil SSO). No copies credenciales AWS en `.tf`, Dockerfile, Actions ni Git. La identidad debe poder crear los recursos descritos y pasar el rol IAM a EC2.
3. Genera la llave local y configura variables:

```powershell
ssh-keygen -t ed25519 -f "$env:USERPROFILE/.ssh/aguafix-iii" -C "aguafix-iii"
Copy-Item terraform.tfvars.example terraform.tfvars
```

Completa rutas locales, usuario/contraseña No-IP, clave de BD (16+ caracteres), JWT (32+), correo remitente y contraseña de aplicación, y `crew_email` de la cuadrilla. Usa una llave de despliegue sin passphrase para Actions. La privada permanece fuera del repo y en GitHub Secrets; Terraform registra la pública. Ningún valor de entorno puede contener saltos de línea.

Ya se incluyeron `docker_user=paugonzr` y `noip_hostname=pgrpetradarapi.ddns.net` en el ejemplo. Comprueba el hostname y pulsa Confirmar en No-IP si muestra el aviso de vencimiento. No hace falta crear otro; es la excepción manual de la consigna.

## Aplicar

```powershell
terraform init
terraform fmt -check -recursive
terraform validate
terraform test
terraform plan
terraform apply
terraform output ip
terraform output -raw api_url
terraform output -raw front_url
terraform output -raw ssh
terraform output bucket
```

`terraform test` usa un provider simulado y no crea infraestructura real. `terraform apply` sí crea recursos facturables. El hostname/URL es sensitive por la consigna; usa `output -raw api_url` para mostrar solo la URL, sin credenciales, en el video.

`apply` no espera al bootstrap: deja unos minutos para instalar paquetes, descargar imágenes, ejecutar migraciones y propagar DNS. El comando SSH sale en los outputs. Diagnóstico: `sudo cloud-init status --wait`, `sudo systemctl status aguafix` y `sudo journalctl -u aguafix --no-pager`. Las actualizaciones normales se hacen por Actions.

## No-IP

`user_data` configura el cliente Python que obtiene la IP pública mediante IMDSv2 y llama a `https://dynupdate.no-ip.com/nic/update`. Se revisa cada cinco minutos y solo actualiza si cambió la IP. Respuestas good/nochg se consideran correctas. Los errores permanentes de credenciales/hostname detienen el timer; después de corregir la configuración se debe reactivarlo o reemplazar la EC2 con Terraform.

## GitHub Secrets en API y front

- `DOCKER_USER`: `paugonzr`.
- `DOCKER_PASSWORD`: token Docker Hub con escritura.
- `EC2_HOST`: IP del output de Terraform.
- `EC2_SSH_KEY`: contenido completo de la privada local.
- `EC2_KNOWN_HOSTS`: entrada `IP_PUBLICA ssh-ed25519 CLAVE_PUBLICA_DEL_HOST`. Obtén la clave pública desde el log de arranque de EC2 usando AWS CLI o la consola de AWS. En clientes compatibles también puedes usar `ssh-keyscan`, comprobando la huella contra ese log. El workflow exige StrictHostKeyChecking.

No muestres esos secretos en el video. Haz un push después de configurarlos y verifica que Deploy over SSH no se haya omitido.

## Actualización y datos

`deploy-api.sh` usa `docker compose pull`, ejecuta migraciones y hace `docker compose up -d`; espera la salud de la nueva API y recrea Nginx para resolver su IP. `deploy-front.sh` actualiza solo el front. Ambos serializan cambios con flock. PostgreSQL no expone un puerto público.

El SSH por defecto admite los runners hospedados de GitHub, de IP variable. Con un runner de IP fija restringe `ssh_cidr`. La API usa un rol IAM y no necesita claves AWS en contenedores.

Cambiar user_data reemplaza EC2 y elimina el volumen local de PostgreSQL. Haz respaldo si necesitas conservarlo. `sensitive` no cifra secretos en estado/user_data; protege ambos y nunca los subas.

## Destrucción al final del video

```powershell
terraform destroy
```

Revisa y confirma cuando hayas terminado de grabar. El ejemplo incluye `allow_destroy_bucket=true`, así que destruir elimina también las imágenes. Si es false, un bucket con objetos impide destruirlo. No se borran el hostname, repositorios remotos ni la llave local.

Conserva `.terraform.lock.hcl` en Git. Ignora `.terraform/`, `terraform.tfvars`, `*.auto.tfvars`, estados, planes y llaves.

Referencias: [No-IP](https://developer.noip.com/reference/nic_update), [Compose pull](https://docs.docker.com/reference/cli/docker/compose/pull/), [Terraform EC2](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/instance).

Los archivos Linux de cloud-init se normalizan a LF aunque Terraform se ejecute desde Windows. Una prueba automatizada verifica que no contengan retornos CR.
