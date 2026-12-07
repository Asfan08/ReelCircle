// Maps HTTP methods to controller actions for one resource.
const express = require('express');
const { asyncHandler } = require('../middleware/errorHandler');

function resourceRouter(controller) {
  const router = express.Router();
  router.get('/', asyncHandler(controller.list));      // read all / delta sync
  router.get('/:id', asyncHandler(controller.get));    // read one
  router.post('/', asyncHandler(controller.create));   // create
  router.put('/:id', asyncHandler(controller.update)); // update (or upsert)
  router.delete('/:id', asyncHandler(controller.remove)); // delete
  return router;
}

module.exports = { resourceRouter };
