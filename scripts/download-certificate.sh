#!/usr/bin/env bash
set -euo pipefail
umask 077

mkdir -p "$(dirname "$PFX_PATH")"
temp=$(mktemp "${PFX_PATH}.XXXXXXXX")
trap 'rm -f "$temp"' EXIT

az storage blob download --subscription "$AZURE_SUBSCRIPTION" \
  --auth-mode key --account-name "$STORAGE_ACCOUNT" \
  --container-name "$STORAGE_CONTAINER" --name "$BLOB_NAME" \
  --file "$temp" --overwrite true --only-show-errors --output none
test -s "$temp"
mv -f "$temp" "$PFX_PATH"
printf 'PFX downloaded to %s\n' "$PFX_PATH"
