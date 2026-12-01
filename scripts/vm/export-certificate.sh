#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ $# != 2 || -z ${SUDO_USER:-} ]]; then
  echo "On the VM, run: sudo bash export-certificate.sh <domain> <email>" >&2
  exit 2
fi

domain=$1
email=$2
owner=$SUDO_USER
if [[ ! $domain =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$ ]]; then
  echo "Enter the DNS name without '*.', for example certex.example.com." >&2
  exit 2
fi

credentials=""
trap 'rm -f credentials "${credentials:-}"' EXIT
{
  IFS= read -r cf_token
  IFS= read -r password
} < credentials
rm -f credentials

credentials=$(mktemp /root/certbot-cloudflare.XXXXXXXX)
printf 'dns_cloudflare_api_token = %s\n' "$cf_token" > "$credentials"
unset cf_token

options=(certonly --non-interactive --agree-tos --email "$email"
  --dns-cloudflare --dns-cloudflare-credentials "$credentials"
  --dns-cloudflare-propagation-seconds 30 --cert-name "$domain"
  --key-type rsa -d "$domain" -d "*.$domain")
/snap/bin/certbot "${options[@]}" --dry-run
/snap/bin/certbot "${options[@]}"

live="/etc/letsencrypt/live/$domain"
pfx="$domain.pfx"

printf '%s\n' "$password" |
  openssl pkcs12 -export -chain -inkey "$live/privkey.pem" -in "$live/cert.pem" \
    -untrusted "$live/chain.pem" -CAfile /etc/ssl/certs/ca-certificates.crt \
    -out "$pfx" -passout stdin
printf '%s\n' "$password" | openssl pkcs12 -in "$pfx" -noout -passin stdin
chown "$owner" "$pfx"
printf 'PFX: %s\n' "$pfx"
