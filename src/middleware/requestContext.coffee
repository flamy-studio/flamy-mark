# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
{ randomUUID } = require 'crypto'

requestIdMiddleware = (req, res, next) ->
  incomingRequestId = req.headers['x-request-id']
  normalizedRequestId = if typeof incomingRequestId is 'string' then incomingRequestId.trim() else ''

  unless /^[A-Za-z0-9._-]{1,128}$/.test(normalizedRequestId)
    normalizedRequestId = randomUUID()

  req.headers['x-request-id'] = normalizedRequestId
  req.requestId = normalizedRequestId
  res.locals.requestId = normalizedRequestId
  res.setHeader 'X-Request-Id', normalizedRequestId
  next()

module.exports = { requestIdMiddleware }
