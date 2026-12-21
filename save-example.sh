#!/usr/bin/env bash
# Facilitator: after a Fabric-Builder release, make your current exports the workshop example.
#   1. Export the example design (Containerlab) and its configs (SR Linux) from the live site
#   2. Drag both into exports/ and check them with ./build-lab.sh
#   3. Run ./save-example.sh  - copies them into examples/ and pushes to GitHub
set -euo pipefail
cd "$(dirname "$0")"
shopt -s nullglob
t=(exports/*.clab.yml exports/*.clab.yaml); c=(exports/*.txt)
[[ ${#t[@]} -gt 0 && ${#c[@]} -gt 0 ]] || { echo "Put a .clab.yml and a configs .txt in exports/ first."; exit 1; }
topo=$(ls -t "${t[@]}" | head -1); cfg=$(ls -t "${c[@]}" | head -1)
out=$(python3 fb2clab.py "$cfg" "$topo" --out /tmp/check.clab.yml --config-dir /tmp/check-configs 2>&1) || {
  echo "fb2clab.py could not read these files:"; echo "$out"; exit 1; }
if grep -q "^NOTE:" <<<"$out"; then
  echo "These configs are from a Fabric-Builder release older than fb-v190."
  echo "Hard-refresh fabric-builder.com, download them again, and rerun. Nothing was saved."
  exit 1
fi
if ! grep -q "multipath ebgp maximum-paths" "$cfg"; then
  echo "These configs have no BGP multipath line, so they predate fb-v190."
  echo "Hard-refresh fabric-builder.com, download them again, and rerun. Nothing was saved."
  exit 1
fi
cp "$cfg" examples/all-configs.txt
cp "$topo" examples/example-3-stage-leaf-spine.clab.yml
git add examples/all-configs.txt examples/example-3-stage-leaf-spine.clab.yml
git commit -m "Refresh workshop example from Fabric-Builder ($(date +%Y-%m-%d))"
git push
echo "Saved. New codespaces use these files for ./build-lab.sh --example"
