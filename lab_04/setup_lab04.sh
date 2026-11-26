#!/usr/bin/env bash
# ==============================================================================
# Developer Tools — Lab 04: Remote Linux Server (Permissions, apt & systemd)
# Workspace generator script (setup_lab04.sh)
# ==============================================================================
set -e

TARGET_DIR="workspace"

echo "Setting up Lab 04 permissions exercise in ./${TARGET_DIR} ..."
echo "(You may be prompted for your sudo password once to create a root-owned file.)"

# Clean up previous workspace if re-running (sudo needed for root-owned file)
if [ -d "${TARGET_DIR}" ]; then
    chmod -R u+rwx "${TARGET_DIR}" 2>/dev/null || true
    sudo rm -rf "${TARGET_DIR}"
fi

mkdir -p "${TARGET_DIR}/locked_dir"

# 1. Script missing execute (+x) permission
cat << 'EOF' > "${TARGET_DIR}/deploy.sh"
#!/usr/bin/env bash
echo "[OK] Deployment script executed successfully on $(hostname)!"
EOF
chmod 644 "${TARGET_DIR}/deploy.sh"

# 2. Secrets file with overly permissive (world-writable) permissions
cat << 'EOF' > "${TARGET_DIR}/.secrets.env"
# Sensitive server credentials (must be readable ONLY by owner: chmod 600)
API_SECRET=SWPS_LINUX_SERVER_2026
DB_PASSWORD=do_not_commit_secrets_to_git
EOF
chmod 666 "${TARGET_DIR}/.secrets.env"

# 3. Directory missing execute (x) bit so user cannot traverse into it
cat << 'EOF' > "${TARGET_DIR}/locked_dir/server_note.txt"
==================================================
SERVER AUDIT NOTE
==================================================
Well done fixing directory execute permissions!
Include the following audit code in your custom
Nginx HTML page (/var/www/dev-tools/index.html):

SERVER_AUDIT_CODE=UBUNTU_2604_OPS
==================================================
EOF
chmod 644 "${TARGET_DIR}/locked_dir/server_note.txt"
chmod 600 "${TARGET_DIR}/locked_dir"

# 4. File owned by root:root so student must take ownership with sudo chown
cat << 'EOF' > "${TARGET_DIR}/readonly_note.txt"
This file was originally created by the root administrator.
Take ownership using 'sudo chown' and append your username below:
EOF
chmod 644 "${TARGET_DIR}/readonly_note.txt"
sudo chown root:root "${TARGET_DIR}/readonly_note.txt"

echo ""
echo "Done! Your Lab 04 workspace is ready in ./${TARGET_DIR}"
echo "Next step: run 'ls -la ${TARGET_DIR}/' and follow Practical Exercise 1."
