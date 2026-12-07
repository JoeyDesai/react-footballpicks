# Getting the picks site running again

In December 2026 attackers broke into the picks server through the Vite **dev server**, which was serving the website to the internet. The fix is to never run the dev server on the server again. You have two ways to get the website back up. Pick one.

Both ways need the cleanup in step 1 first.

## 1. Clean up the server (do this first, either way)

1. **Stop the Vite dev server for good.** Find it with `pm2 list` (or `ps aux | grep vite`). Remove it with `pm2 delete <name>` and `pm2 save`. Do not start `npm run dev`, `npm run preview` or `vite` on the server again.
2. **Run the check script** and send the output to Joey. It only reads; it changes nothing:
   ```bash
   cd /path/to/react-footballpicks
   git pull
   sudo sh scripts/check-server.sh > check.txt 2>&1
   ```
3. **Clean or rebuild the machine.** The attackers could run any command as the user that ran Vite. A fresh OS install is the only way to be sure. If that's too much, at least:
   - delete every `node_modules` folder and reinstall with `npm ci`
   - delete every file the check script lists
   - remove any SSH key in `~/.ssh/authorized_keys` you don't recognise
4. **Change every password and key the server could read.** These should all be treated as stolen:
   - **The Postgres password** for `footballusr`. Change it in Postgres, then in `backend/config/app.js` on the server only. Don't push it to GitHub, because this repo is public.
   - **The session secret**, also in `backend/config/app.js`. Change it to any long random string.
   - **GitHub tokens and SSH keys** stored on that machine.
   - **Your Claude login**, if Claude Code was signed in on that machine. Sign out of all sessions on claude.ai, then sign in again.
5. **Start the API again:** `pm2 restart football-picks-backend`. Then check that https://fpapi.jasetheace.com/api/check-session shows `{"authenticated":false}`.

## 2a. Option A: Joey hosts the website on Cloudflare (easiest)

The website is just files, so Cloudflare can serve it for free. Your API and database stay on your server, exactly as they are now.

What you do:
1. Sign in at https://dash.cloudflare.com, open the account that has `jasetheace.com`, and go to **Manage Account → Members → Invite**.
2. Invite `joey@jhdesai.com` as an Administrator.

What Joey does (about 10 minutes):
- Points `footballpicks.jasetheace.com` at Cloudflare.
- Publishes the website, and publishes it again whenever it changes.

After that, your server only runs the API (`fpapi.jasetheace.com`). You can delete the `footballpicks.jasetheace.com` block from your openresty config. You only redeploy when something in `backend/` changes.

## 2b. Option B: serve the built website from your own server

This turns the website into plain files that openresty hands out. No Vite program runs.

1. Build the website:
   ```bash
   cd /path/to/react-footballpicks
   git pull
   cd football-picks-app
   rm -rf node_modules
   npm ci
   npm run build
   ```
   This creates the `football-picks-app/dist/` folder.
2. In your openresty config, find the `server` block for `footballpicks.jasetheace.com`. Replace its `location /` block, the one with `proxy_pass` to port 5173, with:
   ```nginx
   root /path/to/react-footballpicks/football-picks-app/dist;
   index index.html;

   location / {
       try_files $uri $uri/ /index.html;
   }
   ```
   Keep your existing `listen` and `ssl_certificate` lines. The README's "Configure Nginx / OpenResty" section has a full example.
3. Test the config and reload:
   ```bash
   sudo openresty -t
   sudo openresty -s reload
   ```
4. Check that it worked:
   ```bash
   curl -s https://footballpicks.jasetheace.com/@vite/client | head -c 40
   ```
   - It should print `<!doctype html>`. If it prints JavaScript, Vite is still serving the site.
   - Then open the site and log in.
   - If you get a 403 error, openresty can't read the `dist` folder. Give its user read access to that folder and to every folder above it.

To update the website later, run `git pull`, `npm ci` and `npm run build` in `football-picks-app`. Nothing needs restarting.
