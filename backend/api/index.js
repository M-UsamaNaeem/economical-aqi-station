'use strict';

module.exports = async function handler(req, res) {
  try {
    // Restore original URL path when Vercel rewrites "/(.*)" -> "/api/index.js?__route=/$1"
    if (req.url && req.url.includes('__route=')) {
      const parsed = new URL(req.url, 'http://localhost');
      let route = parsed.searchParams.get('__route') || '/';
      if (!route.startsWith('/')) route = `/${route}`;
      parsed.searchParams.delete('__route');
      const qs = parsed.searchParams.toString();
      req.url = qs ? `${route}?${qs}` : route;
    }

    const serverHandler = require('../src/server');
    return await serverHandler(req, res);
  } catch (err) {
    console.error('Vercel bootstrap error:', err);
    res.writeHead(500, {
      'Content-Type': 'application/json; charset=utf-8',
      'Access-Control-Allow-Origin': '*',
    });
    res.end(
      JSON.stringify({
        error: err?.message || 'Bootstrap error',
        code: err?.code || null,
      })
    );
  }
};
