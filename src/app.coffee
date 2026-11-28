# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
express = require 'express'
morgan = require 'morgan'
path = require 'path'
helmet = require 'helmet'
expressLayouts = require 'express-ejs-layouts'
constants = require './config/constants'
logger = require './config/logger'
{ i18nMiddleware } = require './middleware/i18n'
{ requestIdMiddleware } = require './middleware/requestContext'
{ errorHandler, notFoundHandler } = require './middleware/errorHandler'
{ apiJsonLimiter, uploadLimiter } = require './middleware/rateLimiter'
webRoutes = require './routes/web'
apiRoutes = require './routes/api'

app = express()
app.disable 'x-powered-by'
app.set 'trust proxy', constants.SECURITY.TRUST_PROXY_HOPS or false
app.set 'query parser', 'simple'
app.set 'view engine', 'ejs'
app.set 'views', path.join(process.cwd(), 'views')
app.set 'layout', 'layouts/main'
app.use expressLayouts
# Existing UI uses inline scripts and HTMX script fragments; CSP migration is separate.
app.use helmet({ contentSecurityPolicy: false, strictTransportSecurity: false, referrerPolicy: { policy: 'no-referrer' } })
app.use requestIdMiddleware
app.use i18nMiddleware
app.use (req, res, next) ->
  res.locals.isProduction = process.env.NODE_ENV is 'production'
  res.locals.seo = null
  next()
app.use express.static(path.join(process.cwd(), 'public'), { maxAge: '1d', etag: true })
app.use (req, res, next) ->
  res.setHeader 'Cache-Control', 'no-store'
  next()

morgan.token 'safe-path', (req) ->
  if /^\/(download|result)\//i.test(req.path) then '/result/[redacted]' else req.path
app.use morgan ':method :safe-path :status :response-time ms reqId=:req[x-request-id]',
  stream:
    write: (message) -> logger.http message.trim()

# Shared admission before body parsers, including preview and web forms.
activeConversions = 0
app.use (req, res, next) ->
  if req.method is 'POST' and /^\/(?:api\/v1\/convert|convert|preview)\/?$/i.test(req.path)
    limiter = if req.is('multipart/form-data') then uploadLimiter else apiJsonLimiter
    return limiter req, res, (err) ->
      return next(err) if err?
      if activeConversions >= constants.LIMITS.MAX_ACTIVE_REQUESTS
        AppError = require './errors/AppError'
        return next new AppError('Too many active conversions', 503)
      activeConversions += 1
      released = false
      release = ->
        return if released
        released = true
        activeConversions -= 1
      res.once 'finish', release
      res.once 'close', release
      next()
  next()

jsonParser = express.json({ limit: '2mb', inflate: false })
formParser = express.urlencoded({ extended: false, limit: '2mb', parameterLimit: 32, inflate: false })
app.use (req, res, next) ->
  if req.method is 'POST' and /^\/(?:api\/v1\/convert|convert|preview)\/?$/i.test(req.path)
    return jsonParser req, res, (err) ->
      return next(err) if err?
      formParser(req, res, next)
  next()
app.use '/', webRoutes
app.use '/api', apiRoutes
app.use notFoundHandler
app.use errorHandler
module.exports = app
