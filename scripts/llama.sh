#!/usr/bin/env bash
set -euo pipefail

. "$SNAP/bin/backend.sh"

exec "$SNAP/bin/llama" "$@"
