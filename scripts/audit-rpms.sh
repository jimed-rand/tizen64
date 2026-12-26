#!/bin/bash
# Static pre-build audit for all Tizen64 RPM specs against installed-packages-table.txt.
# Checks:
#   1. rpmspec -P syntax validity for every spec
#   2. Every BuildRequires exists in installed-packages-table.txt or sibling packaging/rpm/ specs
#   3. Bash syntax check for build-rpms.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT_DIR"

echo "=== 1. Bash syntax check ==="
bash -n scripts/build-rpms.sh scripts/build-local-repo.sh scripts/build-kiwi.sh scripts/finalize-hybrid-image.sh
echo "OK"

echo "=== 2. rpmspec -P parse check ==="
fail=0
for s in packaging/rpm/*/*.spec; do
    if ! rpmspec -P "$s" >/dev/null 2>&1; then
        echo "[FAIL] $s"
        fail=1
    fi
done
[ "$fail" -eq 0 ] && echo "OK ($(ls packaging/rpm/*/*.spec | wc -l) specs)" || exit 1

echo "=== 3. BuildRequires vs installed-packages-table.txt ==="
python3 - <<'EOF'
import glob, re, sys

df_pkgs = set()
for line in open("installed-packages-table.txt"):
    if line.startswith("i"):
        parts = line.split("|")
        if len(parts) >= 2:
            df_pkgs.add(parts[1].strip())

own_pkgs = set()
reqs = {}
for spec in sorted(glob.glob("packaging/rpm/*/*.spec")):
    txt = open(spec).read()
    name = re.search(r"^Name:\s+(\S+)", txt, re.M).group(1)
    own_pkgs.add(name)
    own_pkgs.add(f"{name}-devel")
    for r in re.findall(r"^BuildRequires:\s+(.+)", txt, re.M):
        for tok in r.split():
            if tok in (">=", "<=", "=", ">", "<") or re.match(r"^\d", tok):
                break
            reqs.setdefault(tok, []).append(name)

missing = {k: sorted(set(v)) for k, v in reqs.items() if k not in df_pkgs and k not in own_pkgs}
if missing:
    print("FAIL: Missing BuildRequires in installed-packages-table.txt:")
    for k in sorted(missing):
        print(f"  - {k}: required by {', '.join(missing[k])}")
    sys.exit(1)
print("OK: All BuildRequires accounted for.")
EOF
