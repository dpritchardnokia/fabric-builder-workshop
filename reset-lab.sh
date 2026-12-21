#!/usr/bin/env bash
# Start over: stops the lab, deletes the generated files and empties exports/.
# Your repository files and examples/ are left alone.
set -uo pipefail
cd "$(dirname "$0")"
if [[ -f lab.clab.yml ]]; then containerlab destroy -t lab.clab.yml --cleanup >/dev/null 2>&1; fi
rm -rf configs lab.clab.yml clab-*/ .lab.clab.yml.bak
find exports -type f ! -name README.md -delete
echo "Clean. Drag new Fabric-Builder exports into exports/ and run ./build-lab.sh"
