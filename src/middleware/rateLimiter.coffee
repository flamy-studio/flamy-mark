# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
rateLimit = require 'express-rate-limit'
constants = require '../config/constants'
logger = require '../config/logger'
AppError = require '../errors/AppError'

apiJsonLimiter = rateLimit
  windowMs: constants.RATE_LIMIT.WINDOW
  max: constants.RATE_LIMIT.JSON_MAX
  standardHeaders: true
  legacyHeaders: false
  message:
    error: 'RateLimitError'
    message: 'Too many requests'
    details: "Maximum #{constants.RATE_LIMIT.JSON_MAX} requests per #{constants.RATE_LIMIT.WINDOW / 1000} seconds"
  handler: (req, res, next, options) ->
    logger.warn 'Rate limit exceeded', { requestId: req.requestId }
    unless /^\/api(?:\/|$)/i.test(req.path)
      err = new AppError(options.message.message, 429)
      err.code = 'RATE_LIMIT_EXCEEDED'
      return next(err)
    res.status(429).json Object.assign({}, options.message, {
      code: 'RATE_LIMIT_EXCEEDED'
      requestId: req.requestId
    })

# Более строгий лимитер для загрузки файлов
uploadLimiter = rateLimit
  windowMs: constants.RATE_LIMIT.WINDOW
  max: constants.RATE_LIMIT.UPLOAD_MAX
  standardHeaders: true
  legacyHeaders: false
  message:
    error: 'RateLimitError'
    message: 'Too many upload requests'
    details: "Maximum #{constants.RATE_LIMIT.UPLOAD_MAX} file uploads per #{constants.RATE_LIMIT.WINDOW / 1000} seconds"
  handler: (req, res, next, options) ->
    logger.warn 'Rate limit exceeded', { requestId: req.requestId }
    unless /^\/api(?:\/|$)/i.test(req.path)
      err = new AppError(options.message.message, 429)
      err.code = 'RATE_LIMIT_EXCEEDED'
      return next(err)
    res.status(429).json Object.assign({}, options.message, {
      code: 'RATE_LIMIT_EXCEEDED'
      requestId: req.requestId
    })

module.exports = { apiJsonLimiter, uploadLimiter }
