import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

// https://vite.dev/config/
// The dev server is for local development only: it listens on localhost and
// must never be exposed to the internet. Production serves the built `dist/`
// folder as static files (see "Linux Server Deployment" in the README).
export default defineConfig({
  plugins: [react()],
  server: {
    port: 5173
  }
})
