'use strict';

module.exports = async function handler(req, res) {
  try {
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
