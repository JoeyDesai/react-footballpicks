// Serves the built site from Cloudflare and forwards /api/* to the picks API.
// The API rejects browser requests from any origin but footballpicks.jasetheace.com,
// so same-origin requests are forwarded with that Origin. Requests from other sites
// are refused here, which keeps the API's CSRF check meaningful.
const API = 'https://fpapi.jasetheace.com';
const API_ORIGIN = 'https://footballpicks.jasetheace.com';

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (!url.pathname.startsWith('/api/')) return env.ASSETS.fetch(request);

    const origin = request.headers.get('Origin');
    if (origin && origin !== url.origin) {
      return Response.json({ success: false, error: 'Invalid request origin' }, { status: 403 });
    }

    const headers = new Headers(request.headers);
    headers.delete('Host');
    if (origin) headers.set('Origin', API_ORIGIN);

    let upstream;
    try {
      upstream = await fetch(API + url.pathname + url.search, {
        method: request.method,
        headers,
        body: ['GET', 'HEAD'].includes(request.method) ? undefined : request.body,
        redirect: 'manual',
      });
    } catch (err) {
      console.error('picks API unreachable:', String(err));
      return Response.json({ success: false, error: 'Picks server unreachable' }, { status: 502 });
    }

    // The session cookie is first-party here, so it no longer needs SameSite=None.
    const out = new Headers(upstream.headers);
    out.delete('Set-Cookie');
    for (const c of upstream.headers.getSetCookie()) {
      out.append('Set-Cookie', c.replace(/;\s*SameSite=None/i, '; SameSite=Lax'));
    }
    return new Response(upstream.body, { status: upstream.status, headers: out });
  },
};
