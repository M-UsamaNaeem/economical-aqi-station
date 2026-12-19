'use strict';

const { handleServerlessRequest } = require('../src/server');

module.exports = async function handler(req, res) {
  try {
    return await handleServerlessRequest(req, res);
  } catch (err) {
    console.error('Vercel handler error:', err);
    res.writeHead(500, {
      'Content-Type': 'application/json; charset=utf-8',
      'Access-Control-Allow-Origin': '*',
    });
    res.end(
      JSON.stringify({
        error: err?.message || 'Serverless invocation error',
        code: err?.code || null,
      })
    );
  }
};
