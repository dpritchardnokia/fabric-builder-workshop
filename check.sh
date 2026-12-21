#!/usr/bin/env bash
# Lab 0: checks the codespace and downloads the SR Linux image.
set -euo pipefail
cd "$(dirname "$0")"
source ./lab.env

echo "Waiting for Docker to start..."
for i in $(seq 1 30); do docker info >/dev/null 2>&1 && break; sleep 2; done
docker info >/dev/null 2>&1 || { echo "FAIL: Docker isn't running. Rebuild the codespace (Ctrl/Cmd+Shift+P > Codespaces: Rebuild Container)."; exit 1; }
echo "OK   Docker is running"

containerlab version >/dev/null && echo "OK   Containerlab $(containerlab version | awk '/version:/{print $2; exit}')"
python3 -c "import yaml" 2>/dev/null || pip install --user --quiet pyyaml
python3 -c "import yaml" && echo "OK   Python YAML library"

echo "Downloading $SRL_IMAGE (a minute or two the first time)..."
docker pull --quiet "$SRL_IMAGE" >/dev/null
echo "OK   SR Linux image ready"
echo
echo "All set. Leave this codespace open, or reopen it from github.com/codespaces on the day."
