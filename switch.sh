#!/bin/bash
# Usage: ./switch.sh 1920x1200
set -euo pipefail
MODE="${1:?usage: switch.sh <width>x<height> (e.g. 1920x1200)}"
open -g "aspectra://set/$MODE"
echo "Requested: $MODE"