#!/usr/bin/env bash
set -euo pipefail

sudo snap install --classic certbot
sudo snap set certbot trust-plugin-with-root=ok
sudo snap install certbot-dns-cloudflare
sudo snap connect certbot:plugin certbot-dns-cloudflare

if ! command -v openssl >/dev/null; then
  sudo apt-get update
  sudo apt-get install -y openssl
fi

if ! command -v azcopy >/dev/null; then
  temp=$(mktemp -d)
  trap 'rm -rf "$temp"' EXIT
  curl -fsSL --retry 3 https://aka.ms/downloadazcopy-v10-linux -o "$temp/azcopy.tar.gz"
  tar -xzf "$temp/azcopy.tar.gz" --strip-components=1 -C "$temp" --wildcards '*/azcopy'
  sudo install -m 755 "$temp/azcopy" /usr/local/bin/azcopy
fi
