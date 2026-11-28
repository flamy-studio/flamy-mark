# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
helmet = require 'helmet'
cors = require 'cors'
constants = require '../config/constants'
AppError = require '../errors/AppError'

buildApiCorsMiddleware = ->
  allowedOrigins = constants.SECURITY.API_CORS_ORIGINS

  if allowedOrigins.length is 0
    return cors()

  cors
    origin: (origin, callback) ->
      return callback(null, true) unless origin?
      if origin in allowedOrigins
        callback(null, true)
      else
        callback(new AppError('CORS origin is not allowed', 403))

apiHelmet = helmet
  contentSecurityPolicy: false
  strictTransportSecurity: false
  referrerPolicy: { policy: 'no-referrer' }

apiCors = buildApiCorsMiddleware()

module.exports = { apiHelmet, apiCors }
