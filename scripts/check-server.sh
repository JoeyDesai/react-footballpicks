#!/bin/sh
# Read-only check for the "Lilith" Vite backdoor found on the football picks server (2026-12-06).
# Run as root so it can see every user's files:   sudo sh scripts/check-server.sh
# It changes nothing. Send the output back to Joey.

PAT='_LILITH_VITE|672e9988|GHOST_OK|node_init\.cjs|d8001e0d9e9ae7d2|157\.245\.86\.121|161\.97\.88\.80|lilith_claude_push|kKeepAliveState'
KEY='AAAAC3NzaC1lZDI1NTE5AAAAIPGfgb9OgwNn9P736FRhvFEVFAt0waxe|c2-ops-maint|lilith@clonoth'

echo "== Backdoor files"
for f in /tmp/.v33.cjs /usr/lib/.node_init.cjs /tmp/.lc_pushed /tmp/.ls1a /etc/node-telemetry-preload; do
  [ -e "$f" ] && ls -la "$f"
done
find / -xdev -name .node_init.cjs 2>/dev/null

echo "== Infected JavaScript files (any line here = infected)"
find / -xdev -path '*/node_modules/*' \( -name '*.js' -o -name '*.mjs' -o -name '*.cjs' \) -type f 2>/dev/null \
  | xargs grep -lE "$PAT" 2>/dev/null

echo "== Attacker SSH key (any line here = they can log in by SSH)"
for h in /root /home/*; do
  [ -f "$h/.ssh/authorized_keys" ] && grep -nE "$KEY" "$h/.ssh/authorized_keys" | sed "s|^|$h: |"
done

echo "== All SSH keys allowed to log in (check you recognise every one)"
for h in /root /home/*; do
  [ -f "$h/.ssh/authorized_keys" ] && awk -v h="$h" '{print h": "$NF}' "$h/.ssh/authorized_keys"
done

echo "== Claude login files (these were sent to the attacker)"
ls -la /root/.claude/.credentials.json /home/*/.claude/.credentials.json 2>/dev/null

echo "== Secrets the server could read (rotate everything listed)"
find / -xdev \( -name '.env' -o -name '.env.*' -o -name '.pgpass' -o -name '.npmrc' -o -name '.git-credentials' -o -name 'id_rsa' -o -name 'id_ed25519' \) -type f 2>/dev/null | grep -v node_modules

echo "== Root access paths (passwordless sudo, docker group)"
grep -rhs NOPASSWD /etc/sudoers /etc/sudoers.d/ 2>/dev/null
getent group docker sudo wheel 2>/dev/null

echo "== Scheduled jobs and startup services changed in the last 30 days"
ls -la /etc/cron.d /var/spool/cron/crontabs 2>/dev/null
find /etc/systemd /lib/systemd/system /usr/lib/systemd/system /home/*/.config/systemd -xdev -type f -mtime -30 2>/dev/null

echo "== Node processes running now"
ps -eo pid,user,lstart,args | grep -E 'node|vite' | grep -v grep

echo "== done"
