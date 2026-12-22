#!/usr/bin/env bash
# Lab 5: builds the lab from your Fabric-Builder exports and starts it.
#   ./build-lab.sh             your files in exports/
#   ./build-lab.sh             at most MAX_SWITCHES switches (lab.env), so it fits a 4-core codespace
#   ./build-lab.sh --full      every switch in the design (needs a bigger machine)
#   ./build-lab.sh --light     the 4 switches named in lab.env
#   ./build-lab.sh --example   the facilitator's files in examples/
set -euo pipefail
cd "$(dirname "$0")"
source ./lab.env

dir=exports; extra=(); full=no; light=no
for arg in "$@"; do
  case "$arg" in
    --light)   light=yes; extra+=(--nodes "$LIGHT_NODES") ;;
    --full)    full=yes ;;
    --example) dir=examples ;;
    *) echo "Unknown option: $arg (use --full, --light and/or --example)"; exit 1 ;;
  esac
done
if [[ $full == no && $light == no ]]; then extra+=(--max-nodes "${MAX_SWITCHES:-5}"); fi

shopt -s nullglob
# Newest file wins, so you can drag in a fresh export without deleting the old one.
pick() {  # pick <label> <glob...>
  local label=$1; shift
  local files=("$@")
  if [[ ${#files[@]} -eq 0 ]]; then
    echo "No $label in $dir/. Drag it into the $dir folder in the Explorer." >&2; return 1
  fi
  local newest; newest=$(ls -t "${files[@]}" | head -1)
  for f in "${files[@]}"; do [[ "$f" != "$newest" ]] && echo "  (skipping older $label: $f)" >&2; done
  echo "$newest"
}
topo=$(pick "Containerlab export (.clab.yml)" "$dir"/*.clab.yml "$dir"/*.clab.yaml) || exit 1
cfg=$(pick "configs download (.txt)" "$dir"/*.txt) || exit 1
echo "Topology: $topo"
echo "Configs:  $cfg"

python3 fb2clab.py "$cfg" "$topo" --image "$SRL_IMAGE" \
  --out lab.clab.yml --short-names "${extra[@]}"

# Stop whatever lab is running, then start this one. --all, not -t lab.clab.yml:
# that file now describes the NEW lab, so a previous lab built from a different
# design (or from --example) would be left running, and its switches would block
# this lab's switch names. A codespace only ever runs one lab.
containerlab destroy --all --cleanup >/dev/null 2>&1 || true
containerlab deploy -t lab.clab.yml
echo
echo "Lab is up. Log in with:  ssh admin@leaf-01   (no password; if asked: NokiaSrl1!)"
echo "Stop it with:            containerlab destroy -t lab.clab.yml --cleanup"
