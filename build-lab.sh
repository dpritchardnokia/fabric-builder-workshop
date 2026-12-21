#!/usr/bin/env bash
# Lab 5: builds the lab from your Fabric-Builder exports and starts it.
#   ./build-lab.sh             your files in exports/
#   ./build-lab.sh --light     4 switches instead of 8
#   ./build-lab.sh --example   the facilitator's files in examples/
set -euo pipefail
cd "$(dirname "$0")"
source ./lab.env

dir=exports; extra=()
for arg in "$@"; do
  case "$arg" in
    --light)   extra+=(--nodes "$LIGHT_NODES") ;;
    --example) dir=examples ;;
    *) echo "Unknown option: $arg (use --light and/or --example)"; exit 1 ;;
  esac
done

shopt -s nullglob
topos=("$dir"/*.clab.yml "$dir"/*.clab.yaml)
cfgs=("$dir"/*.txt)
if [[ ${#topos[@]} -ne 1 ]]; then
  echo "Put exactly one Containerlab export (.clab.yml) in $dir/ - found ${#topos[@]}."; exit 1
fi
if [[ ${#cfgs[@]} -ne 1 ]]; then
  echo "Put exactly one configs download (.txt) in $dir/ - found ${#cfgs[@]}."; exit 1
fi
echo "Topology: ${topos[0]}"
echo "Configs:  ${cfgs[0]}"

python3 fb2clab.py "${cfgs[0]}" "${topos[0]}" --image "$SRL_IMAGE" \
  --out lab.clab.yml --short-names "${extra[@]}"

# Replace any lab already running, then start this one.
if [[ -f lab.clab.yml ]]; then containerlab destroy -t lab.clab.yml --cleanup >/dev/null 2>&1 || true; fi
containerlab deploy -t lab.clab.yml
echo
echo "Lab is up. Log in with:  ssh admin@leaf-01   (password NokiaSrl1!)"
echo "Stop it with:            containerlab destroy -t lab.clab.yml --cleanup"
