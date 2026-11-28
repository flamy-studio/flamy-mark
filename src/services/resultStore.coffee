# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
{ createClient } = require 'redis'
{ randomUUID } = require 'crypto'
constants = require '../config/constants'
logger = require '../config/logger'
AppError = require '../errors/AppError'
NotFoundError = require '../errors/NotFoundError'

client = null
isReady = false

resultKey = (id) -> "#{constants.REDIS.KEY_PREFIX}:result:#{id}"

connect = ->
  return if client? and isReady

  client = createClient
    url: constants.REDIS.URL
    disableOfflineQueue: true
    socket: { connectTimeout: 5000 }

  client.on 'error', (err) ->
    isReady = false
    logger.error 'Redis connection error'

  client.on 'ready', ->
    isReady = true
    logger.info 'Redis ready'

  client.on 'end', ->
    isReady = false
    logger.warn 'Redis connection closed'

  await client.connect()

ensureReady = ->
  unless client?.isReady and isReady
    throw new AppError('Result storage is unavailable', 503)

saveResult = (text, meta = {}) ->
  ensureReady()

  id = randomUUID()
  key = resultKey(id)

  payload =
    text: text
    lang: meta.lang or 'en'
    createdAt: Date.now()

  await client.set key, JSON.stringify(payload),
    EX: constants.RESULT_CACHE.TTL_SECONDS

  id

getResult = (id) ->
  unless /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(id)
    throw new NotFoundError('Result expired or not found')
  ensureReady()
  key = resultKey(id)
  raw = await client.get(key)

  unless raw?
    throw new NotFoundError('Result expired or not found')

  JSON.parse(raw)

getResultText = (id) ->
  data = await getResult(id)
  data.text

getResultPreview = (id) ->
  text = await getResultText(id)
  previewLimit = constants.RESULT_CACHE.PREVIEW_CHARS
  preview = text.slice(0, previewLimit)

  text: text
  preview: preview
  isTruncated: text.length > previewLimit

deleteResult = (id) ->
  ensureReady()
  await client.del(resultKey(id))

disconnect = ->
  if client?
    await client.quit()
    isReady = false

module.exports =
  isReady: -> Boolean(client?.isReady)
  connect: connect
  disconnect: disconnect
  saveResult: saveResult
  getResultText: getResultText
  getResultPreview: getResultPreview
  deleteResult: deleteResult
