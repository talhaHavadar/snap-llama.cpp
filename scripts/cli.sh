#!/usr/bin/env bash
set -euo pipefail

. "$SNAP/bin/backend.sh"

if [ $# -eq 0 ]; then
  echo "Usage: llama-cpp <subcommand> [args...]"
  echo "Example: llama-cpp cli --help"
  echo
  echo "Available subcommands:"
  ls "$SNAP/bin/" | sed -n 's/^llama-/  /p'
  echo
  echo "For serve/cli/download/service, see: llama-cpp.llama"
  echo
  echo "Backend: ${backend:-cpu}"
  echo "  Configure persistently: sudo snap set llama-cpp backend={cpu,hip,cuda,vulkan,opencl,sycl,auto}"
  echo "  Override per-run:       LLAMA_CPP_BACKEND=... llama-cpp ..."
  exit 1
fi

cmd="$1"; shift
exec "$SNAP/bin/llama-$cmd" "$@"
