# Lab 04: Remote Linux Server — SSH, Permissions, Packages & Services (Ubuntu Server 26.04)

## Learning outcomes

After this lab you will be able to:

- connect securely to a remote Ubuntu Server 26.04 machine over SSH using **PuTTY** and forward a remote port via an **SSH tunnel**,
- read and modify Linux file and directory permissions (`ls -l`, `chmod` symbolic and octal modes) and ownership (`chown`, `sudo`),
- configure **SSH key authentication** between a remote Linux server and GitHub (`ssh-keygen`, `~/.ssh/id_ed25519`),
- update system package lists, search, install, inspect, and remove software using **`apt`**,
- install, configure, validate, and manage a real Linux system service (**Nginx**) with **`systemd`** (`systemctl` and `journalctl`),
- collect verifiable server diagnostics and commit them to your GitHub repository.

---

## Before you start (PuTTY setup on Windows)

Starting from this lab, you are working on your **own dedicated remote Ubuntu Server 26.04** machine with `sudo` privileges. Because it is a headless server (no graphical desktop), you will connect to it from Windows using **PuTTY** over **SSH (Secure Shell)**.

### Connecting with PuTTY

1. Open **PuTTY** on your Windows machine.
2. In the **Session** category:
   - **Host Name (or IP address):** enter the IP address or hostname provided by the instructor.
   - **Port:** `22`
   - **Connection type:** `SSH`
3. *(Recommended — set up SSH port forwarding now for Part 4)*:
   - In the left tree, expand **Connection → SSH → Tunnels**.
   - **Source port:** `8080`
   - **Destination:** `127.0.0.1:8080`
   - Keep **Local** and **Auto** selected and click **Add**. You should see `L8080   127.0.0.1:8080` in the forwarded ports list.
   - *(You can also add this tunnel later during an active session via Right-click on the PuTTY window title bar → **Change Settings...** → **Connection → SSH → Tunnels** → **Apply**.)*
4. Go back to **Session** (top of the left tree), type a name under **Saved Sessions** (e.g., `swps-ubuntu`), and click **Save**. Next time you only need to double-click `swps-ubuntu`!
5. Click **Open**.
   - On the first connection, PuTTY displays a **Security Alert** showing the server's SSH host key fingerprint. Click **Accept**.
   - Log in with the username and password provided by the instructor. *(Note: when typing a password in Linux/SSH, nothing appears on screen—not even `*` characters. Just type it and press `Enter`.)*

> **PuTTY Copy & Paste Tips (Important!):**
> - **Copy:** simply highlight text in PuTTY with your left mouse button — it is copied to the Windows clipboard automatically. **Do not press `Ctrl+C`** to copy (`Ctrl+C` cancels the running command in Linux!).
> - **Paste:** **right-click** inside the PuTTY window (or press `Shift+Insert`).

---

## 0. Remote server orientation

Once logged into your Ubuntu Server 26.04 machine via PuTTY, inspect the system you are working on:

```bash
whoami              # your username on the server
id                  # your user ID (UID), group ID (GID), and groups (look for 'sudo')
hostname            # name of this server
lsb_release -a      # Ubuntu version information
uptime              # how long the server has been running & load average
ip -br a            # network interfaces and IP addresses
df -h               # disk space usage (human-readable)
free -h             # RAM and swap memory usage
```

Check that your user can run administrative commands with `sudo` (you will be asked for your Linux password):

```bash
sudo whoami         # should print: root
```

---

## 1. Authenticating the server to GitHub (SSH keys) & cloning `dev-tools-linux`

In Labs 01–02 on Windows, Git Credential Manager opened a browser to sign you into GitHub. On a remote Linux server without a browser, the standard way to authenticate with GitHub is an **SSH key pair** (a **private key** that stays on the server, and a **public key** that you upload to GitHub).

We will also create one repository named **`dev-tools-linux`** that you will use for Lab 04 and all upcoming Linux labs.

### 1.1 Configure Git identity on the server

```bash
git --version
git config --global user.name "Your Name"
git config --global user.email "your-github-email@example.com"
git config --global init.defaultBranch main
```

### 1.2 Generate an SSH key pair

Run the following command (replace the email with your GitHub email). Press **`Enter`** three times to accept the default file path (`~/.ssh/id_ed25519`) and an empty passphrase (for lab convenience):

```bash
ssh-keygen -t ed25519 -C "your-github-email@example.com"
```

Inspect the permissions of the generated `~/.ssh` directory and key files:

```bash
ls -ld ~/.ssh
ls -la ~/.ssh
```

Notice two things:
- `~/.ssh` has permissions `drwx------` (`700`) — only you can enter it.
- `id_ed25519` (the **private** key) has `-rw-------` (`600`) — SSH refuses to use a private key if other users can read it!
- `id_ed25519.pub` (the **public** key) has `-rw-r--r--` (`644`) — safe to share.

### 1.3 Add the public key to GitHub

1. Print your **public** key in PuTTY:
   ```bash
   cat ~/.ssh/id_ed25519.pub
   ```
2. Highlight the entire output line (`ssh-ed25519 AAAA...`) in PuTTY with your mouse (it is copied automatically).
3. In your Windows browser, open [github.com/settings/keys](https://github.com/settings/keys), click **New SSH key**, give it a title (e.g., `SWPS Ubuntu Server`), paste the key, and click **Add SSH key**.
4. Test the connection from PuTTY:
   ```bash
   ssh -T git@github.com
   ```
   Type `yes` when asked about GitHub's host authenticity. You should see:
   `Hi <your-username>! You've successfully authenticated, but GitHub does not provide shell access.`

### 1.4 Create and clone `dev-tools-linux`

1. On [github.com](https://github.com), click **New repository**.
2. Name it **`dev-tools-linux`**, check **Add a README file**, and click **Create repository**.
3. On your Ubuntu server, clone it using the **SSH** URL (notice `git@github.com:...`, not `https://`):
   ```bash
   cd ~
   git clone git@github.com:<your-username>/dev-tools-linux.git
   cd dev-tools-linux
   mkdir -p lab_04/reports
   cd lab_04
   ```

---

## 2. File permissions, ownership & `sudo`

Every file and directory in Linux has an **owner (user)**, a **group**, and a set of **permissions** for three categories: **user (`u`)**, **group (`g`)**, and **others (`o`)**.

When you run `ls -l`, the first column shows 10 characters:

```
- rwx r-x r--   1 student student  256 Nov 23 18:00 deploy.sh
│ └─┬ └─┬ └─┬
│   │   │   └── others (o): read only (r-- = 4)
│   │   └────── group  (g): read + execute (r-x = 5)
│   └────────── owner  (u): read + write + execute (rwx = 7)
└────────────── file type: '-' = regular file, 'd' = directory, 'l' = symlink
```

### Permission bits & octal (numeric) values

| Letter | Value | Meaning on a **file** | Meaning on a **directory** |
| --- | --- | --- | --- |
| `r` | `4` | Read file contents | List filenames inside (`ls`) |
| `w` | `2` | Modify file contents | Create, rename, or delete files inside |
| `x` | `1` | Run the file as a program/script | Enter the directory (`cd`) and access files inside |
| `-` | `0` | Permission denied | Permission denied |

Common octal presets you will see everywhere on Linux servers:

| Mode | Symbolic | Typical use |
| --- | --- | --- |
| `755` | `rwxr-xr-x` | Executable scripts, programs, public directories (e.g., `/var/www`) |
| `644` | `rw-r--r--` | Normal text/config/HTML files (owner edits, everyone reads) |
| `600` | `rw-------` | Private secrets, `.env` files, SSH private keys (`~/.ssh/id_ed25519`) |
| `700` | `rwx------` | Private directories (`~/.ssh`) |

### Key commands

```bash
chmod +x script.sh               # symbolic: add execute permission
chmod u+x,go-w script.sh         # symbolic: add x for owner, remove w for group & others
chmod 755 script.sh              # octal: rwxr-xr-x
chmod 600 .secrets.env           # octal: rw-------
sudo chown student:student file  # change owner and group of a file
```

### Practical Exercise 1: Fixing broken deployment permissions

Make sure you are inside `~/dev-tools-linux/lab_04`. Download the helper scripts and run `setup_lab04.sh` (it uses `sudo` once to create a `root`-owned file):

```bash
curl -sO https://raw.githubusercontent.com/kropiak/swps-developer-tools-2026/main/lab_04/setup_lab04.sh
curl -sO https://raw.githubusercontent.com/kropiak/swps-developer-tools-2026/main/lab_04/verify_lab04.sh
bash setup_lab04.sh
```

*(If the repository URL differs, copy `setup_lab04.sh` and `verify_lab04.sh` provided by the instructor into `~/dev-tools-linux/lab_04`.)*

Inspect the generated `workspace/` directory:

```bash
ls -la workspace/
```

Fix all four permission and ownership issues:

1. **Make `workspace/deploy.sh` executable:**
   - First try running `./workspace/deploy.sh` — notice `Permission denied`.
   - Set its permissions to `755` (`chmod 755 workspace/deploy.sh`) and run `./workspace/deploy.sh` again to confirm it succeeds.
2. **Lock down `workspace/.secrets.env`:**
   - Notice it currently has `-rw-rw-rw-` (`666`) — anyone on the system can read or overwrite secrets!
   - Restrict it so **only the owner** can read and write it (`chmod 600 workspace/.secrets.env`).
3. **Unlock `workspace/locked_dir`:**
   - Try running `ls workspace/locked_dir` or `cat workspace/locked_dir/server_note.txt`. Because the directory lacks the execute (`x`) bit (`drw-------`), you cannot traverse into it!
   - Fix the directory permissions to `755` (`chmod 755 workspace/locked_dir`).
   - Read `workspace/locked_dir/server_note.txt` with `cat` and note the **`SERVER_AUDIT_CODE`** inside—you will need it in Part 4!
4. **Take ownership of `workspace/readonly_note.txt`:**
   - Notice `ls -la workspace/` shows `root root` as the owner. Try running `echo "test" >> workspace/readonly_note.txt` — you will get `Permission denied`.
   - Change the owner and group to your own user:
     ```bash
     sudo chown "$USER:$USER" workspace/readonly_note.txt
     ```
   - Append your username to the file:
     ```bash
     echo "Owner: $(whoami)" >> workspace/readonly_note.txt
     ```
5. **Prevent secrets from being committed to Git:**
   Create `~/dev-tools-linux/lab_04/.gitignore` so `.secrets.env` is never pushed to GitHub:
   ```bash
   echo "workspace/.secrets.env" > .gitignore
   ```

---

## 3. Package management with `apt`

On Ubuntu and Debian-based Linux distributions, software is installed and updated from official repositories using **APT** (`apt`).

| Command | Purpose |
| --- | --- |
| `sudo apt update` | Refresh the local list of available packages and versions (does **not** install anything yet) |
| `apt list --upgradable` | Show which installed packages have newer versions available |
| `sudo apt upgrade` | Upgrade installed packages to their latest versions |
| `apt search <keyword>` | Search repositories for packages matching a keyword |
| `apt show <package>` | Display package description, version, size, and dependencies |
| `sudo apt install <pkg>` | Install one or more packages (`-y` confirms automatically) |
| `sudo apt remove <pkg>` | Remove a package (keeps system config files; use `purge` to remove configs too) |
| `sudo apt autoremove` | Remove orphaned dependency packages no longer needed |

### Practical Exercise 2: Updating indexes and managing packages

1. **Refresh package lists and inspect upgradable packages:**
   ```bash
   sudo apt update
   apt list --upgradable | head -n 15
   ```
2. **Search and inspect a package before installing:**
   ```bash
   apt search "^tree$"
   apt show tree
   ```
3. **Install useful CLI tools (`tree` and `curl`):**
   ```bash
   sudo apt install -y tree curl
   ```
   Test `tree` on your repository:
   ```bash
   tree -a -I .git ~/dev-tools-linux
   ```
4. **Practice installing and removing a package:**
   Install the fun terminal package `cowsay`, test it, and then cleanly remove it:
   ```bash
   sudo apt install -y cowsay
   /usr/games/cowsay "Ubuntu 26.04 ready!"
   sudo apt remove -y cowsay
   sudo apt autoremove -y
   ```

---

## 4. Managing system services (`systemd`) — Nginx deployment

Most background services on modern Linux servers (web servers, databases, SSH daemon, Docker) are managed by **`systemd`** using the `systemctl` command, and their logs are queried with **`journalctl`**.

| Command | Purpose |
| --- | --- |
| `systemctl status <service>` | Show current state, PID, memory usage, and recent log lines (`q` to quit) |
| `systemctl is-active <service>` | Print `active` or `inactive` (great for scripts) |
| `systemctl is-enabled <service>` | Print `enabled` or `disabled` (whether it starts automatically at boot) |
| `sudo systemctl start <service>` | Start a stopped service |
| `sudo systemctl stop <service>` | Stop a running service |
| `sudo systemctl restart <service>` | Stop and start a service (brief interruption) |
| `sudo systemctl reload <service>` | Reload configuration without dropping active connections |
| `sudo systemctl enable <service>` | Start service automatically when the server boots |
| `sudo systemctl disable <service>` | Do not start service automatically at boot |
| `journalctl -u <service> -n 20 --no-pager` | View the last 20 systemd log entries for `<service>` |

### Practical Exercise 3: Full service lifecycle with Nginx

In this scenario you will install **Nginx** (a lightweight, high-performance web server), practice stopping and starting the service, deploy a custom web page with proper directory permissions, configure Nginx to serve it on port **`8080`**, validate the configuration, and inspect it both locally via `curl` and from your Windows browser through a **PuTTY SSH tunnel**.

#### Step 4.1 — Install Nginx and inspect its service state

```bash
sudo apt install -y nginx
systemctl status nginx --no-pager
systemctl is-active nginx
systemctl is-enabled nginx
```

Check which network ports are listening on the server (`-t` TCP, `-u` UDP, `-l` listening, `-n` numeric ports):

```bash
ss -tuln
```

You should see port `22` (SSH) and port `80` (Nginx default). Test the default page locally:

```bash
curl -I http://localhost
```

#### Step 4.2 — Practice stopping and starting the service

Stop Nginx and verify that connections are now refused:

```bash
sudo systemctl stop nginx
systemctl is-active nginx
curl -I http://localhost
```

You should see `inactive` and `curl: (7) Failed to connect to localhost port 80`. Now start it again and make sure it is enabled on boot:

```bash
sudo systemctl start nginx
sudo systemctl enable nginx
systemctl is-active nginx
```

#### Step 4.3 — Create a custom web root with proper ownership and permissions

Create `/var/www/dev-tools`, assign ownership to your user (so you can edit files without `sudo`), and set standard web permissions (`755` for the directory, `644` for HTML files):

```bash
sudo mkdir -p /var/www/dev-tools
sudo chown -R "$USER:$USER" /var/www/dev-tools
chmod 755 /var/www/dev-tools
```

Now create `/var/www/dev-tools/index.html` using `nano` or `vim`:

```bash
nano /var/www/dev-tools/index.html
```

Paste the following HTML (replace `<your-name>` and `<your-github-username>` with your own details, and keep the exact `SERVER_AUDIT_CODE` you found in `workspace/locked_dir/server_note.txt`):

```html
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>SWPS Developer Tools — Lab 04</title>
</head>
<body>
    <h1>Hello from Ubuntu Server 26.04!</h1>
    <p>Maintainer: &lt;your-name&gt; (&lt;your-github-username&gt;)</p>
    <p>Server Audit Code: UBUNTU_2604_OPS</p>
</body>
</html>
```

Save and exit (`Ctrl+O`, `Enter`, `Ctrl+X`), then set file permissions to `644`:

```bash
chmod 644 /var/www/dev-tools/index.html
ls -la /var/www/dev-tools/
```

#### Step 4.4 — Configure a custom Nginx site on port `8080`

Nginx stores site definitions in `/etc/nginx/sites-available/` and activates them via symbolic links (`ln -s`) in `/etc/nginx/sites-enabled/`.

Create a new configuration file using `sudo nano`:

```bash
sudo nano /etc/nginx/sites-available/dev-tools.conf
```

Add the following server block:

```nginx
server {
    listen 8080;
    server_name localhost;

    root /var/www/dev-tools;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }
}
```

Save and exit. Enable the site by creating a symbolic link into `sites-enabled/`:

```bash
sudo ln -sf /etc/nginx/sites-available/dev-tools.conf /etc/nginx/sites-enabled/dev-tools.conf
ls -la /etc/nginx/sites-enabled/
```

#### Step 4.5 — Validate configuration, reload Nginx, and test

Always test your configuration syntax **before** reloading a production service:

```bash
sudo nginx -t
```

You should see `syntax is ok` and `test is successful`. Now apply the configuration without dropping connections using `reload`:

```bash
sudo systemctl reload nginx
ss -tuln | grep 8080
```

Test your new site locally from the terminal:

```bash
curl -s http://localhost:8080
```

#### Step 4.6 — View your remote server in your Windows browser (PuTTY SSH Tunnel)

Port `8080` on the remote server is usually not exposed directly to the public network. Instead, you can reach it securely through your SSH connection using **PuTTY Local Port Forwarding**:

```
[Windows Browser]  --->  localhost:8080  ===(SSH Tunnel via PuTTY)===>  [Ubuntu Server] 127.0.0.1:8080 (Nginx)
```

1. If you did not add the tunnel before connecting:
   - Right-click the **PuTTY window title bar** → click **Change Settings...**
   - Go to **Connection → SSH → Tunnels**.
   - Enter **Source port:** `8080`, **Destination:** `127.0.0.1:8080`, select **Local**, click **Add**, then click **Apply**.
2. Open your web browser on Windows (Chrome / Edge / Firefox) and navigate to:
   **`http://localhost:8080`**
3. Refresh the page a couple of times, then check the live service logs back in PuTTY:
   ```bash
   journalctl -u nginx -n 10 --no-pager
   tail -n 5 /var/log/nginx/access.log
   ```

---

## 5. Collecting server evidence, verification & submission

Because your instructor grades your work via GitHub (and cannot see your live `/etc/nginx` directly from GitHub), you will save concrete evidence of your server configuration and status into `~/dev-tools-linux/lab_04/reports/`.

Make sure you are in `~/dev-tools-linux/lab_04`:

```bash
cd ~/dev-tools-linux/lab_04
mkdir -p reports

# 1. Copy your Nginx site configuration
cp /etc/nginx/sites-available/dev-tools.conf reports/dev-tools.conf

# 2. Save the HTTP response from your custom Nginx site
curl -s http://localhost:8080 > reports/curl_output.html

# 3. Save the systemd service status, listening port, and recent logs
{
  echo "=== NGINX VERSION ==="
  nginx -v 2>&1
  echo "=== SYSTEMD STATUS ==="
  echo "is-active: $(systemctl is-active nginx)"
  echo "is-enabled: $(systemctl is-enabled nginx)"
  echo "=== LISTENING PORT 8080 ==="
  ss -tuln | grep 8080
  echo "=== RECENT JOURNALCTL LOGS ==="
  journalctl -u nginx -n 10 --no-pager
} > reports/service_status.txt

# 4. Save a permissions audit of workspace/ and /var/www/dev-tools
{
  echo "=== WORKSPACE PERMISSIONS ==="
  ls -la workspace/
  echo "=== WEB ROOT PERMISSIONS ==="
  ls -la /var/www/dev-tools/
} > reports/permissions_audit.txt
```

### Run the self-verification script

```bash
bash verify_lab04.sh
```

Every check should print **`[OK]`**. Once all checks pass, inspect `git status` (make sure `workspace/.secrets.env` is **not** staged!), commit your work, and push to GitHub over SSH:

```bash
cd ~/dev-tools-linux
git status
git add lab_04/
git commit -m "Complete Lab 04: permissions, apt, Nginx service and audit reports"
git push
```

Submit the link to your `dev-tools-linux` repository on GitHub in Google Classroom (assignment *Lab 04*).

### Grading (8 points)

| Criterion | Points |
| --- | --- |
| Permissions and ownership fixed in `workspace/` (`deploy.sh`, `.secrets.env`, `locked_dir`, `readonly_note.txt`) | 2 |
| Packages managed via `apt` (`tree`, `curl`, `nginx` installed) | 1 |
| Custom Nginx site configured on port `8080`, validated (`nginx -t`), active & enabled via `systemd` | 2 |
| All server evidence reports generated in `lab_04/reports/` and `verify_lab04.sh` passes | 2 |
| SSH key authentication configured, repo pushed to GitHub (`dev-tools-linux/lab_04`) & activity during class | 1 |

---

## Troubleshooting

| Problem | Solution |
| --- | --- |
| `Permission denied` when editing `/etc/nginx/...` or running `apt` | Administrative operations require `sudo` (e.g., `sudo nano /etc/nginx/sites-available/dev-tools.conf`). |
| `Permission denied (publickey)` on `git clone` or `git push` | Verify you added `~/.ssh/id_ed25519.pub` (the `.pub` file!) to GitHub Settings → SSH keys, and test with `ssh -T git@github.com`. |
| `Ctrl+C` in PuTTY did not copy text | In PuTTY, simply **highlighting text** with the mouse copies it. Right-click pastes. `Ctrl+C` interrupts the running command. |
| `sudo nginx -t` reports a syntax error | Check for missing semicolons `;` or braces `{ }` in `/etc/nginx/sites-available/dev-tools.conf`. |
| `http://localhost:8080` does not open in Windows browser | First verify `curl -s http://localhost:8080` works inside PuTTY. Then check PuTTY **Change Settings → Connection → SSH → Tunnels** has `L8080 127.0.0.1:8080` and you clicked **Add** and **Apply**. |
| `setup_lab04.sh` left broken files and I want to reset Part 1 | Re-run `bash setup_lab04.sh` from `~/dev-tools-linux/lab_04` to recreate `workspace/` cleanly. |

---

## Command cheat sheet

| Command | Purpose |
| --- | --- |
| `ls -la` | list all files with permissions, owner, group, and sizes |
| `chmod 755 <file>` / `chmod +x <file>` | make a file/script executable |
| `chmod 600 <file>` | restrict file access to owner only (secrets, SSH keys) |
| `sudo chown user:group <path>` | change owner and group of a file or directory |
| `ssh-keygen -t ed25519` | generate an Ed25519 SSH key pair |
| `ssh -T git@github.com` | test SSH authentication to GitHub |
| `sudo apt update` | refresh package index from repositories |
| `sudo apt install -y <pkg>` | install a package |
| `sudo apt remove -y <pkg>` | remove a package |
| `systemctl status <svc>` | inspect service status and recent logs |
| `sudo systemctl start\|stop\|restart\|reload <svc>` | control a running service |
| `sudo systemctl enable\|disable <svc>` | enable/disable automatic start at boot |
| `journalctl -u <svc> -n 20 --no-pager` | view recent systemd logs for a service |
| `sudo nginx -t` | validate Nginx configuration syntax |
| `ss -tuln` | list listening TCP/UDP network ports |
| `curl -s http://localhost:8080` | fetch HTTP response from a local web service |

---

## Practice in your own pace with fun

- [OverTheWire: Bandit](https://overthewire.org/wargames/bandit/) — practice SSH, permissions, and Linux server skills level by level.
- [Chmod Calculator](https://chmod-calculator.com/) — interactive visual tool to practice converting between `rwx` symbolic permissions and octal numbers (`755`, `644`, `600`).
- [Ubuntu Server Documentation](https://documentation.ubuntu.com/server/) — official reference for Ubuntu Server administration, `apt`, and `systemd`.
