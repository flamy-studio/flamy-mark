# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
logger = require '../config/logger'
constants = require '../config/constants'
NotFoundError = require '../errors/NotFoundError'
AppError = require '../errors/AppError'

notFoundHandler = (req, res, next) -> next new NotFoundError()

errorHandler = (err, req, res, next) ->
  return next(err) if res.headersSent
  status = err.status or err.statusCode or 500
  status = 500 unless Number.isInteger(status) and 400 <= status <= 599
  name = err.name or 'Error'
  code = err.code or 'INTERNAL_ERROR'
  message = if err instanceof AppError and status < 500 then err.message else 'Request failed'
  details = if err instanceof AppError and status < 500 and status isnt 422 then err.details else null
  if name is 'MulterError'
    status = 400
    name = 'ValidationError'
    code = 'VALIDATION_ERROR'
    message = 'Invalid multipart upload'
    if err.code is 'LIMIT_FILE_SIZE'
      message = 'File too large'
      details = "Maximum file size: #{constants.FILES.MAX_SIZE} bytes"
  else if err.type is 'entity.parse.failed'
    status = 400
    name = 'ValidationError'
    code = 'VALIDATION_ERROR'
    message = 'Malformed request body'
  else if status is 413
    message = 'Request body too large'
  else if status >= 500
    message = if status is 503 then 'Service temporarily unavailable' else 'Internal server error'
  logData = { status, code, requestId: req.requestId }
  if status >= 500
    logger.error 'Request failed', logData
  else
    logger.warn 'Request failed', logData
  res.setHeader 'Cache-Control', 'no-store'
  if /^\/api(?:\/|$)/i.test(req.path)
    payload = { error: name, code, message, requestId: req.requestId }
    payload.details = details if details
    return res.status(status).json payload
  if req.headers['hx-request'] is 'true'
    return res.status(status).render 'fragments/error', { layout: false, error: message, status }
  targetPage = if /^\/preview(?:\/|$)/i.test(req.path) then 'pages/preview' else 'pages/index'
  viewData = { error: message, status, result: null, seo: { robots: 'noindex,nofollow' } }
  if targetPage is 'pages/preview'
    viewData.previewHtml = ''
    viewData.sourceMarkdown = ''
  res.status(status).render targetPage, viewData

module.exports = { errorHandler, notFoundHandler }
