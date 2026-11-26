#!/usr/bin/env bash
# ==============================================================================
# Developer Tools — Lab 04: Self-Verification Script (verify_lab04.sh)
# ==============================================================================

# Detect base lab_04 directory
if [ -d "workspace" ]; then
    BASE_DIR="."
elif [ -d "lab_04/workspace" ]; then
    BASE_DIR="lab_04"
elif [ -f "deploy.sh" ] && [ -f ".secrets.env" ]; then
    BASE_DIR=".."
else
    echo "[ERROR] Cannot find 'workspace' directory. Run 'bash setup_lab04.sh' inside lab_04/ first."
    exit 1
fi

WDIR="${BASE_DIR}/workspace"
RDIR="${BASE_DIR}/reports"

PASS=0
FAIL=0

check() {
    local description="$1"
    local condition="$2"
    if eval "$condition"; then
        echo "  [OK]   $description"
        PASS=$((PASS + 1))
    else
        echo "  [FAIL] $description"
        FAIL=$((FAIL + 1))
    fi
}

echo "=================================================="
echo " Verifying Lab 04 Tasks (Ubuntu Server 26.04)"
echo "=================================================="

echo ""
echo "--- Part 1: Git & SSH Key Authentication ---"
check "SSH key pair (~/.ssh/id_ed25519 and .pub) exists with 600 permissions" \
    "[ -f \"$HOME/.ssh/id_ed25519\" ] && [ -f \"$HOME/.ssh/id_ed25519.pub\" ] && [ \"\$(stat -c '%a' \"$HOME/.ssh/id_ed25519\")\" = '600' ]"

check "Git repository is configured with an SSH remote (git@github.com:...)" \
    "git -C \"$BASE_DIR\" remote -v 2>/dev/null | grep -q 'git@github.com:'"

echo ""
echo "--- Part 2: File Permissions & Ownership ---"
check "workspace/deploy.sh is executable and runs without error" \
    "[ -x \"$WDIR/deploy.sh\" ] && \"$WDIR/deploy.sh\" >/dev/null 2>&1"

check "workspace/.secrets.env has exact permissions 600" \
    "[ -f \"$WDIR/.secrets.env\" ] && [ \"\$(stat -c '%a' \"$WDIR/.secrets.env\")\" = '600' ]"

check "workspace/locked_dir is accessible and server_note.txt is readable" \
    "[ -x \"$WDIR/locked_dir\" ] && [ -r \"$WDIR/locked_dir/server_note.txt\" ]"

check "workspace/readonly_note.txt is owned by '$USER' and updated with 'Owner:'" \
    "[ -f \"$WDIR/readonly_note.txt\" ] && [ \"\$(stat -c '%U' \"$WDIR/readonly_note.txt\")\" = \"$USER\" ] && grep -q 'Owner:' \"$WDIR/readonly_note.txt\""

check ".gitignore excludes workspace/.secrets.env" \
    "[ -f \"$BASE_DIR/.gitignore\" ] && grep -q 'secrets.env' \"$BASE_DIR/.gitignore\""

echo ""
echo "--- Part 3: Package Management (apt) ---"
check "Packages 'tree' and 'curl' are installed" \
    "command -v tree >/dev/null 2>&1 && command -v curl >/dev/null 2>&1"

check "Package 'nginx' is installed" \
    "command -v nginx >/dev/null 2>&1"

echo ""
echo "--- Part 4: Nginx Service & systemd ---"
check "Nginx service is active (running) and enabled on boot" \
    "systemctl is-active --quiet nginx && systemctl is-enabled --quiet nginx"

check "Custom Nginx config exists in sites-available and is linked in sites-enabled" \
    "[ -f /etc/nginx/sites-available/dev-tools.conf ] && [ -L /etc/nginx/sites-enabled/dev-tools.conf ]"

check "Custom web page /var/www/dev-tools/index.html exists and is readable" \
    "[ -r /var/www/dev-tools/index.html ]"

check "Nginx serves custom page on http://localhost:8080 with audit code UBUNTU_2604_OPS" \
    "curl -sf http://localhost:8080 | grep -q 'UBUNTU_2604_OPS'"

echo ""
echo "--- Part 5: Server Evidence Reports ---"
check "reports/dev-tools.conf exists and configures port 8080" \
    "[ -f \"$RDIR/dev-tools.conf\" ] && grep -q '8080' \"$RDIR/dev-tools.conf\""

check "reports/curl_output.html exists and contains UBUNTU_2604_OPS" \
    "[ -f \"$RDIR/curl_output.html\" ] && grep -q 'UBUNTU_2604_OPS' \"$RDIR/curl_output.html\""

check "reports/service_status.txt exists and records active status & port 8080" \
    "[ -f \"$RDIR/service_status.txt\" ] && grep -q 'active' \"$RDIR/service_status.txt\" && grep -q '8080' \"$RDIR/service_status.txt\""

check "reports/permissions_audit.txt exists and is non-empty" \
    "[ -s \"$RDIR/permissions_audit.txt\" ]"

echo ""
echo "=================================================="
echo " Summary: ${PASS} passed, ${FAIL} failed"
echo "=================================================="

if [ "$FAIL" -eq 0 ]; then
    echo "Congratulations! All checks passed. Commit and push your lab_04/ folder to GitHub!"
    exit 0
else
    echo "Some checks are still failing. Review the items marked [FAIL] above."
    exit 1
fi
