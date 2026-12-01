#!/usr/bin/env bash
set -euo pipefail
umask 077

mkdir -p "$(dirname "$UPLOAD_SAS_PATH")"
temp=$(mktemp "${UPLOAD_SAS_PATH}.XXXXXXXX")
trap 'rm -f "$temp"' EXIT
expiry=$(date -u -v+1H '+%Y-%m-%dT%H:%MZ' 2>/dev/null ||
  date -u -d '+1 hour' '+%Y-%m-%dT%H:%MZ')

az storage blob generate-sas --subscription "$AZURE_SUBSCRIPTION" \
  --auth-mode key --account-name "$STORAGE_ACCOUNT" \
  --container-name "$STORAGE_CONTAINER" --name "$BLOB_NAME" \
  --permissions cw --https-only --expiry "$expiry" --only-show-errors --output tsv > "$temp"
test -s "$temp"
mv -f "$temp" "$UPLOAD_SAS_PATH"
