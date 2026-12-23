#!/bin/bash
# Verify (or bump) pinned repomd.xml SHA-256 checksums in sources.lock over HTTPS.
# Usage:
#   ./scripts/verify-repos.sh [all|rolling|m10]
#   ./scripts/verify-repos.sh --bump [all|rolling|m10]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
LOCK_FILE="$ROOT_DIR/sources.lock"

BUMP=0
TARGET="all"
for arg in "$@"; do
    case "$arg" in
        --bump) BUMP=1 ;;
        all|rolling|m10) TARGET="$arg" ;;
        *)
            echo "Usage: $0 [--bump] [all|rolling|m10]" >&2
            exit 1
            ;;
    esac
done

if [ ! -f "$LOCK_FILE" ]; then
    echo "ERROR: Lockfile not found: $LOCK_FILE" >&2
    exit 1
fi

# shellcheck source=/dev/null
source "$LOCK_FILE"

repos=()
case "$TARGET" in
    rolling) repos=(ROLLING_BASE ROLLING_UNIFIED) ;;
    m10)     repos=(M10_BASE M10_UNIFIED) ;;
    all)     repos=(ROLLING_BASE ROLLING_UNIFIED M10_BASE M10_UNIFIED) ;;
esac

failed=0
for name in "${repos[@]}"; do
    url_var="${name}_URL"
    sha_var="${name}_REPOMD_SHA256"
    url="${!url_var}"
    expected="${!sha_var}"

    case "$url" in
        https://download.tizen.org/*) ;;
        *)
            echo "ERROR: Non-official repo URL in $name: $url" >&2
            exit 1
            ;;
    esac

    actual="$(curl -fsSL "${url}repodata/repomd.xml" | sha256sum | awk '{print $1}')"
    if [ "$BUMP" -eq 1 ]; then
        if [ "$actual" != "$expected" ]; then
            sed -i "s|^${sha_var}=.*|${sha_var}=\"${actual}\"|" "$LOCK_FILE"
            echo "[BUMP] $name: $expected -> $actual"
        else
            echo "[OK]   $name unchanged ($actual)"
        fi
    else
        if [ "$actual" = "$expected" ]; then
            echo "[OK]   $name ($actual)"
        else
            echo "[FAIL] $name SHA-256 mismatch!" >&2
            echo "       expected: $expected" >&2
            echo "       actual:   $actual" >&2
            failed=1
        fi
    fi
done

if [ "$BUMP" -eq 1 ]; then
    today="$(date +%Y-%m-%d)"
    sed -i "s|^LOCK_UPDATED=.*|LOCK_UPDATED=\"${today}\"|" "$LOCK_FILE"
    echo "Updated $LOCK_FILE ($today)."
elif [ "$failed" -ne 0 ]; then
    echo "ERROR: One or more repositories drifted from $LOCK_FILE." >&2
    echo "Review upstream changes, then run: $0 --bump $TARGET" >&2
    exit 1
fi
