#!/usr/bin/env bash
set -euo pipefail

target="${1:-data/raw}"
url="https://www.kaggle.com/api/v1/datasets/download/olistbr/brazilian-ecommerce"

mkdir -p "$target"
curl -fsSL -o "$target/olist.zip" "$url"
unzip -o -q "$target/olist.zip" -d "$target"
rm "$target/olist.zip"
ls -lh "$target"
