# Running the picks website

The website must be served as plain files, never by the Vite dev server (`npm run dev`, `npm run preview` or `vite`). There are two ways to do that. Pick one. The API (`fpapi.jasetheace.com`) keeps running on your server with pm2 either way.

## Option A: Joey hosts the website (easiest)

Joey already runs the website on his Cloudflare account at https://footballpicks.ridgelineva.com. It talks to your API just like the old site did. Your API and database stay on your server, exactly as they are now.

What you do: send the old address to the new one, so old links and bookmarks keep working.
1. In your openresty config, replace everything inside the `server` block for `footballpicks.jasetheace.com` with:
   ```nginx
   listen 443 ssl;
   server_name footballpicks.jasetheace.com;
   # keep your existing ssl_certificate and ssl_certificate_key lines here
   return 301 https://footballpicks.ridgelineva.com$request_uri;
   ```
2. Test the config and reload:
   ```bash
   sudo openresty -t
   sudo openresty -s reload
   ```
3. Open https://footballpicks.jasetheace.com. It should land on footballpicks.ridgelineva.com.

After that, your server only runs the API. Joey publishes website updates. You only redeploy when something in `backend/` changes.

## Option B: serve the built website from your own server

This turns the website into plain files that openresty hands out. No Vite program runs.

1. Make sure nothing runs Vite. Check `pm2 list`. If a dev-server entry is there, run `pm2 delete <name>`, then `pm2 save`.
2. Build the website:
   ```bash
   cd /path/to/react-footballpicks
   git pull
   cd football-picks-app
   npm ci
   npm run build
   ```
   This creates the `football-picks-app/dist/` folder.
3. In your openresty config, find the `server` block for `footballpicks.jasetheace.com`. Replace its `location /` block, the one with `proxy_pass` to port 5173, with:
   ```nginx
   root /path/to/react-footballpicks/football-picks-app/dist;
   index index.html;

   location / {
       try_files $uri $uri/ /index.html;
   }
   ```
   Keep your existing `listen` and `ssl_certificate` lines. The README's "Configure Nginx / OpenResty" section has a full example.
4. Test the config and reload:
   ```bash
   sudo openresty -t
   sudo openresty -s reload
   ```
5. Check that it worked:
   ```bash
   curl -s https://footballpicks.jasetheace.com/@vite/client | head -c 40
   ```
   - It should print `<!doctype html>`. If it prints JavaScript, Vite is still serving the site.
   - Then open the site and log in.
   - If you get a 403 error, openresty can't read the `dist` folder. Give its user read access to that folder and to every folder above it.

To update the website later, run `git pull`, `npm ci` and `npm run build` in `football-picks-app`. Nothing needs restarting.
