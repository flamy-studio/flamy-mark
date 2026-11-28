# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
require('dotenv').config()
process.env.NODE_ENV ?= 'production'

app = require './app'
logger = require './config/logger'
constants = require './config/constants'
resultStore = require './services/resultStore'
workerPool = require './services/workerPool'

port = constants.PORT
env = constants.NODE_ENV

server = null
shuttingDown = false

startServer = ->
  try
    await resultStore.connect()
    workerPool.start() if constants.WORKERS.ENABLED
    server = app.listen port, ->
      logger.info "Flamy Mark running on port #{port} [#{env}]"
    server.requestTimeout = 30000
    server.headersTimeout = 10000
  catch err
    logger.error 'Failed to start server'
    process.exit 1

startServer()

# Корректное завершение сервиса
shutdown = (signal) ->
  return if shuttingDown
  shuttingDown = true
  setTimeout((-> process.exit(1)), 15000).unref()
  logger.info "#{signal} received, shutting down gracefully..."

  finalize = ->
    try
      await workerPool.stop() if constants.WORKERS.ENABLED
    catch err
      logger.warn "Worker pool shutdown warning: #{err.message}"

    try
      await resultStore.disconnect()
    catch err
      logger.warn 'Redis disconnect warning'
    process.exit 0

  if server?
    server.close ->
      logger.info "HTTP server closed"
      finalize()
  else
    finalize()

process.on 'SIGTERM', -> shutdown('SIGTERM')
process.on 'SIGINT',  -> shutdown('SIGINT')

process.on 'unhandledRejection', (reason, promise) ->
  logger.error 'Unhandled promise rejection'
  process.exit 1

process.on 'uncaughtException', (err) ->
  logger.error 'Uncaught exception'
  process.exit 1

module.exports = server
