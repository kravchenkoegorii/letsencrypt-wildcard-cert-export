#!/usr/bin/env bash
set -euo pipefail

IFS= read -r sas < upload-sas
rm -f upload-sas
azcopy copy "$1" "$2?$sas" --overwrite=true --log-level=NONE
