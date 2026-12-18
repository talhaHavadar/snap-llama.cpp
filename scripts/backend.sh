# Sourced by the wrappers. Sets `backend` and the loader environment
# (GGML_BACKEND_PATH, LD_LIBRARY_PATH, ROCm and OpenCL variables). See ADR-0004 and ADR-0005.

# Resolve the requested backend in precedence order:
#   1) LLAMA_CPP_BACKEND env var (per-invocation override)
#   2) snap config (snap set llama-cpp backend=…)
#   3) default: auto
resolve_request() {
  if [ -n "${LLAMA_CPP_BACKEND:-}" ]; then
    echo "$LLAMA_CPP_BACKEND"; return
  fi
  local cfg
  cfg="$(snapctl get backend 2>/dev/null || true)"
  if [ -n "$cfg" ]; then
    echo "$cfg"; return
  fi
  echo "auto"
}

choose_backend() {
  local req; req="$(resolve_request)"
  case "$req" in
    cpu)
      echo ""; return ;;
    hip|cuda|vulkan|opencl|sycl)
      if [ ! -f "$SNAP_COMPONENTS/$req/lib/ggml/backends/libggml-$req.so" ]; then
        echo "llama-cpp: backend='$req' selected but the $req component is not installed." >&2
        echo "  Install it: sudo snap install --devmode llama-cpp+$req" >&2
        echo "  Or change:  sudo snap set llama-cpp backend=auto" >&2
        exit 2
      fi
      echo "$req"; return ;;
    auto)
      for c in hip cuda vulkan opencl; do
        if [ -f "$SNAP_COMPONENTS/$c/lib/ggml/backends/libggml-$c.so" ]; then
          echo "$c"; return
        fi
      done
      echo ""; return ;;
    *)
      echo "llama-cpp: invalid backend='$req' (use cpu|hip|cuda|vulkan|opencl|auto)" >&2
      exit 2 ;;
  esac
}

backend="$(choose_backend)"
if [ -n "$backend" ]; then
  export GGML_BACKEND_PATH="$SNAP_COMPONENTS/$backend/lib/ggml/backends/libggml-$backend.so"
  export LD_LIBRARY_PATH="$SNAP_COMPONENTS/$backend/lib:${LD_LIBRARY_PATH:-}"
  if [ "$backend" = "hip" ]; then
    rocm="$SNAP_COMPONENTS/$backend/opt/rocm"
    export ROCM_PATH="$rocm"
    export HIP_PATH="$rocm"
    export LD_LIBRARY_PATH="$rocm/lib:$rocm/lib/llvm/lib:$rocm/lib/rocm_sysdeps/lib:${LD_LIBRARY_PATH:-}"
  fi
fi

# Add OpenCL ICD override for SYCL backend
if [ "$backend" = "sycl" ]; then
  export OCL_ICD_VENDORS="${SNAP_COMPONENTS}/sycl/etc/OpenCL/vendors"
fi
