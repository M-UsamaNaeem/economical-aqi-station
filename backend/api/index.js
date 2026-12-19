'use strict';

const { handleServerlessRequest } = require('../src/server');

module.exports = async function handler(req, res) {
  return handleServerlessRequest(req, res);
};
