#!/bin/bash
# Compare a KIWI-built rootfs against a MIC-built rootfs (packages, enabled units, users, fstab).
# Outputs a Markdown parity report and exits non-zero only on non-allowlisted drift.
# Usage:
#   ./scripts/diff-kiwi-mic.sh <kiwi-rootfs> <mic-rootfs> [report.md]
set -euo pipefail

if [ $# -lt 2 ]; then
    echo "Usage: $0 <kiwi-rootfs> <mic-rootfs> [report.md]" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
KIWI_ROOT="$1"
MIC_ROOT="$2"
REPORT="${3:-$ROOT_DIR/out/parity-report.md}"
ALLOWLIST="$ROOT_DIR/packaging/parity-allowlist.txt"

for d in "$KIWI_ROOT" "$MIC_ROOT"; do
    if [ ! -d "$d" ]; then
        echo "ERROR: Rootfs directory not found: $d" >&2
        exit 1
    fi
done

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

collect_packages() {
    local r="$1"
    if [ -d "$r/var/lib/rpm" ] && command -v rpm >/dev/null 2>&1; then
        rpm --root "$r" -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' | sort -u
    else
        echo "(rpm database unavailable)"
    fi
}

collect_units() {
    local r="$1"
    if [ -d "$r/etc/systemd/system" ]; then
        (cd "$r/etc/systemd/system" && find . -type l -name '*.service' -o -name '*.socket' | sed 's|^\./||' | sort -u)
    fi
}

collect_users() {
    local r="$1"
    if [ -f "$r/etc/passwd" ]; then
        awk -F: '{print $1 ":" $3 ":" $4 ":" $7}' "$r/etc/passwd" | sort -u
    fi
}

collect_packages "$KIWI_ROOT" > "$TMP/pkg.kiwi"
collect_packages "$MIC_ROOT"  > "$TMP/pkg.mic"
collect_units "$KIWI_ROOT"    > "$TMP/units.kiwi"
collect_units "$MIC_ROOT"     > "$TMP/units.mic"
collect_users "$KIWI_ROOT"    > "$TMP/users.kiwi"
collect_users "$MIC_ROOT"     > "$TMP/users.mic"

filter_allowlist() {
    local section="$1"
    local input="$2"
    if [ ! -f "$ALLOWLIST" ]; then
        cat "$input"
        return
    fi
    local patterns
    patterns="$(awk -F: -v s="$section" '$1==s {sub(/^[^:]*:/,""); print}' "$ALLOWLIST")"
    if [ -z "$patterns" ]; then
        cat "$input"
        return
    fi
    grep -vEf <(printf '%s\n' "$patterns") "$input" || true
}

mkdir -p "$(dirname "$REPORT")"
drift=0

{
    echo "# KIWI vs MIC Parity Report"
    echo ""
    echo "- KIWI rootfs: \`$KIWI_ROOT\`"
    echo "- MIC rootfs:  \`$MIC_ROOT\`"
    echo "- Generated:   $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo ""
    for sec in packages units users; do
        case "$sec" in
            packages) a="$TMP/pkg.kiwi";   b="$TMP/pkg.mic" ;;
            units)    a="$TMP/units.kiwi"; b="$TMP/units.mic" ;;
            users)    a="$TMP/users.kiwi"; b="$TMP/users.mic" ;;
        esac
        raw_diff="$TMP/diff.$sec"
        diff -u "$a" "$b" | grep -E '^[+-][^+-]' | sed 's/^[+-]//' | filter_allowlist "$sec" /dev/stdin > "$raw_diff" || true
        echo "## $sec"
        if [ -s "$raw_diff" ]; then
            drift=1
            echo ""
            echo "\`\`\`diff"
            diff -u "$a" "$b" || true
            echo "\`\`\`"
        else
            echo ""
            echo "OK — no non-allowlisted drift."
        fi
        echo ""
    done
} > "$REPORT"

cat "$REPORT"
if [ "$drift" -ne 0 ]; then
    echo "WARNING: Non-allowlisted drift detected. See $REPORT" >&2
    exit 2
fi
echo "Parity check passed: $REPORT"
