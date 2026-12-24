#!/bin/bash
# Build a local rpm-md repository at out/rpms/repo/<track>/ using createrepo_c.
# Combines out/rpms/common/*.rpm (noarch/kernel/firmware) with out/rpms/<track>/*.rpm
# (plus legacy flat out/rpms/*.rpm if present) so kiwi-ng and mic can consume them at priority 1.
# Usage:
#   ./scripts/build-local-repo.sh [rolling|m10|all]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
RPMS_ROOT="$ROOT_DIR/out/rpms"
TARGET="${1:-all}"

pick_engine() {
    if [ -n "${CONTAINER_ENGINE:-}" ]; then
        echo "$CONTAINER_ENGINE"
    elif command -v podman >/dev/null 2>&1; then
        echo "podman"
    elif command -v docker >/dev/null 2>&1; then
        echo "docker"
    else
        echo "ERROR: Neither podman nor docker found in PATH." >&2
        exit 1
    fi
}

build_one_repo() {
    local track="$1"
    local repo_dir="$RPMS_ROOT/repo/$track"
    local pkg_dir="$repo_dir/packages"
    rm -rf "$repo_dir"
    mkdir -p "$pkg_dir"

    local copied=0
    for src_dir in "$RPMS_ROOT/common" "$RPMS_ROOT/$track" "$RPMS_ROOT"; do
        [ -d "$src_dir" ] || continue
        while IFS= read -r -d '' rpm; do
            case "$(basename "$rpm")" in
                *.src.rpm) continue ;;
            esac
            cp -f "$rpm" "$pkg_dir/"
            copied=$((copied + 1))
        done < <(find "$src_dir" -maxdepth 1 -name '*.rpm' -print0)
    done

    if [ "$copied" -eq 0 ]; then
        echo "ERROR: No binary RPMs found for track '$track' under $RPMS_ROOT" >&2
        exit 1
    fi

    echo "=== Indexing $copied RPM(s) into $repo_dir ==="
    if command -v createrepo_c >/dev/null 2>&1; then
        createrepo_c --no-database "$repo_dir"
    else
        local engine image
        engine="$(pick_engine)"
        image="${TIZEN64_BUILDER_IMAGE:-tizen64-exp-builder:latest}"
        "$engine" run --rm -v "$ROOT_DIR:/workspace:z" "$image" \
            createrepo_c --no-database "/workspace/out/rpms/repo/$track"
    fi
    ls -lh "$repo_dir/repodata/"
}

case "$TARGET" in
    rolling|m10)
        build_one_repo "$TARGET"
        ;;
    all)
        build_one_repo rolling
        build_one_repo m10
        ;;
    *)
        echo "Usage: $0 [rolling|m10|all]" >&2
        exit 1
        ;;
esac
