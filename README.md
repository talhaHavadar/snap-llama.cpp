# Snap of llama.cpp

[![llama-cpp](https://snapcraft.io/llama-cpp/badge.svg)](https://snapcraft.io/llama-cpp)
[![Spread](https://github.com/talhaHavadar/snap-llama.cpp/actions/workflows/spread.yml/badge.svg)](https://github.com/talhaHavadar/snap-llama.cpp/actions/workflows/spread.yml)

`llama.cpp` packaged as a snap. The main snap ships a CPU build that runs
anywhere; optional snap components add GPU backends.

## Install

```bash
# Main snap (CPU, always required)
sudo snap install --edge --devmode llama-cpp

# Optional: add the AMD GPU (HIP/ROCm) backend
sudo snap install --edge --devmode llama-cpp+hip

# Optional: add the NVIDIA GPU (CUDA) backend
sudo snap install --edge --devmode llama-cpp+cuda
```

## Configure the backend

The wrapper picks one GPU backend per invocation. The choice is read from
(highest priority first):

1. `LLAMA_CPP_BACKEND` env var — for one-off overrides.
2. Snap config (`snap set llama-cpp backend=…`) — persistent across reboots
   and refreshes.
3. Default: `auto` — probe `hip`, then `cuda`, fall back to CPU.

```bash
# Persistent: set once, applies to every future invocation
sudo snap set llama-cpp backend=hip
snap get llama-cpp backend           # -> hip

# Per-invocation override (no config change)
LLAMA_CPP_BACKEND=cpu llama-cpp cli --list-devices
```

Valid values: `cpu`, `hip`, `cuda`, `auto`. Invalid values are rejected at
`snap set` time by the configure hook with a clear error.

## Usage

The wrapper appends its first argument to `llama-`, so `llama-cpp cli`
exec's `llama-cli`, `llama-cpp server` exec's `llama-server`, etc.

```bash
# AMD GPU users: join the render/video groups so the snap can access /dev/kfd
sudo usermod -aG video,render "$USER"
# log out and back in for group changes to take effect

# Server
llama-cpp server

# Run inference from a Hugging Face model
llama-cpp cli -hf hugging-quants/Llama-3.2-1B-Instruct-Q8_0-GGUF

# List devices the loaded backend sees
llama-cpp cli --list-devices
```

## Unified `llama` binary

`llama-cpp.llama` runs upstream's unified `llama` binary. Use it for
`serve`, `cli`, `download` and `service`:

```bash
llama-cpp.llama serve
llama-cpp.llama cli -hf hugging-quants/Llama-3.2-1B-Instruct-Q8_0-GGUF
llama-cpp.llama download -hf hugging-quants/Llama-3.2-1B-Instruct-Q8_0-GGUF

# Background router
llama-cpp.llama service start --port 18080
llama-cpp.llama service status
llama-cpp.llama service stop
```

To type `llama` instead, run `sudo snap alias llama-cpp.llama llama`.
`llama-cpp.llama help all` lists the hidden subcommands such as
`completion` and `bench`.

Backend selection (snap config and `LLAMA_CPP_BACKEND`) applies to both
`llama-cpp` and `llama-cpp.llama`.

These tools are not in the unified binary and still need
`llama-cpp <tool>`: `mtmd-cli`, `tokenize`, `gguf-split`, `imatrix`,
`export-lora`, `cvector-generator`, `tts`, `connect`, `results`, and
`rpc-server` if it is built.

Service state (`service.json`, `service.lock`, `service.sock`,
`service.log`) lives in `$SNAP_USER_DATA/.config/llama.cpp/`, which is
`~/snap/llama-cpp/<rev>/.config/llama.cpp/`. The path is per revision and
snapd copies it on refresh. A started service does not survive a refresh,
logout or reboot.

## Architecture

The snap is split into a CPU main snap plus optional GPU backend snap
components, mirroring how Debian packages `ggml` and `llama.cpp`:

- Main snap: `ggml` (built with `GGML_BACKEND_DL=ON GGML_CPU_ALL_VARIANTS=ON`)
  - `llama.cpp` (built with `LLAMA_USE_SYSTEM_GGML=ON`).
- `hip` component: only `libggml-hip.so` and the ROCm runtime libs.
- `cuda` component: only `libggml-cuda.so` and the CUDA runtime libs.

The rationale and trade-offs are recorded as ADRs under
[`docs/adr/`](docs/adr/). Start with
[ADR-0002](docs/adr/0002-split-llama-cpp-snap-into-cpu-main-snap-and-gpu-backend-components.md).

## Building

```bash
snapcraft pack
# produces:
#   llama-cpp_<version>_<arch>.snap         (main snap, small)
#   llama-cpp+hip.comp                      (HIP component, large)
#   llama-cpp+cuda.comp                     (CUDA component, large)
```

Local install for testing:

```bash
sudo snap install --devmode --dangerous llama-cpp_<version>_<arch>.snap
sudo snap install --devmode --dangerous llama-cpp+hip.comp
sudo snap install --devmode --dangerous llama-cpp+cuda.comp
```

## Migrating from earlier versions

Earlier releases bundled every binary inside the `hip` component, so the
main snap was empty. Starting with `b9222-2` the binaries live in the main
snap and the component only carries GPU code. Any script that referenced
absolute paths like `/snap/llama-cpp/components/<rev>/hip/usr/local/bin/llama-cli`
must switch to the wrapper (`llama-cpp cli …`) or use `$PATH`-based
invocation. Standard `llama-cpp …` usage and `snap run llama-cpp …` are
unaffected.
