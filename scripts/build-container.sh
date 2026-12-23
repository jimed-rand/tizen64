#!/bin/bash
# Build the OCI-agnostic Tizen64 Experimental builder container (Podman or Docker)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
IMAGE_NAME="${TIZEN64_BUILDER_IMAGE:-tizen64-exp-builder:latest}"

if [ -n "${CONTAINER_ENGINE:-}" ]; then
    ENGINE="$CONTAINER_ENGINE"
elif command -v podman >/dev/null 2>&1; then
    ENGINE=podman
elif command -v docker >/dev/null 2>&1; then
    ENGINE=docker
else
    echo "ERROR: Neither podman nor docker found in PATH." >&2
    exit 1
fi

echo "Building $IMAGE_NAME with $ENGINE..."
"$ENGINE" build -t "$IMAGE_NAME" "$ROOT_DIR"
echo "Done: $IMAGE_NAME"
