'use strict';

module.exports = async function handler(req, res) {
  try {
    req.url = '/api/health';
    const serverHandler = require('../src/server');
    return await serverHandler(req, res);
  } catch (err) {
    res.writeHead(500, {
      'Content-Type': 'application/json; charset=utf-8',
      'Access-Control-Allow-Origin': '*',
    });
    res.end(JSON.stringify({ error: err?.message || 'Root handler error' }));
  }
};
