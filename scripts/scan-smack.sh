#!/bin/bash
# Scan a Tizen64 rootfs directory for SMACK mount options or xattrs that fail
# when SMACK is disabled at boot (e.g., tmp.mount's smackfsroot=*).
set -euo pipefail

ROOTFS="${1:-}"
if [ -z "$ROOTFS" ] || [ ! -d "$ROOTFS" ]; then
    echo "Usage: $0 /path/to/rootfs" >&2
    exit 1
fi

TARGETS=()
for rel in usr/lib/systemd/system etc/systemd/system etc/fstab etc/profile.d; do
    [ -e "$ROOTFS/$rel" ] && TARGETS+=("$ROOTFS/$rel")
done

if [ ${#TARGETS[@]} -eq 0 ]; then
    echo "OK: No scannable targets found under $ROOTFS"
    exit 0
fi

PATTERN='smackfsroot|smackfsdef|smackfsfloor|smackfshat|smackfsaccess|security\.SMACK64|SmackProcessLabel'
HITS="$(grep -rnE "$PATTERN" "${TARGETS[@]}" 2>/dev/null || true)"

if [ -n "$HITS" ]; then
    echo "WARNING: SMACK assumptions detected under $ROOTFS:"
    echo "$HITS"
    exit 1
fi

echo "OK: No unmitigated SMACK references found under $ROOTFS"
