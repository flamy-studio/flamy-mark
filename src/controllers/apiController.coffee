# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
cleaner = require '../services/markdownCleaner'
workerPool = require '../services/workerPool'
{ buildStats } = require '../utils/counters'
{ readAndCleanFile } = require '../utils/fileHandler'
constants = require '../config/constants'
logger = require '../config/logger'

runClean = (markdown, options) ->
  if constants.WORKERS.ENABLED
    result = await workerPool.runClean(markdown, options)
    result.cleanText
  else
    cleaner.clean(markdown, options)

# POST /api/v1/convert (JSON)
convertJson = (req, res, next) ->
  try
    { markdown, options } = req.body
    logger.info "API convert request", { requestId: req.requestId, options: options }

    cleanText = await runClean(markdown, options)
    stats = buildStats(cleanText)

    # Экспорт в .txt при ?export=true
    if req.query.export is true
      res.setHeader 'Content-Type', 'text/plain; charset=utf-8'
      res.setHeader 'Content-Disposition', 'attachment; filename="cleaned.txt"'
      return res.send cleanText

    res.json
      requestId: req.requestId
      cleanText: cleanText
      wordCount: stats.wordCount
      charCount: stats.charCount

  catch err
    next err

# POST /api/v1/convert (multipart/form-data)
convertFile = (req, res, next) ->
  try
    filePath = req.file.path
    options = req.cleanOptions or {}

    logger.info "API file convert", { requestId: req.requestId, fileSize: req.file.size }

    markdown = readAndCleanFile(filePath)
    cleanText = await runClean(markdown, options)
    stats = buildStats(cleanText)

    if req.query.export is true
      res.setHeader 'Content-Type', 'text/plain; charset=utf-8'
      res.setHeader 'Content-Disposition', "attachment; filename=\"cleaned.txt\""
      return res.send cleanText

    res.json
      requestId: req.requestId
      cleanText: cleanText
      wordCount: stats.wordCount
      charCount: stats.charCount

  catch err
    next err

module.exports = { convertJson, convertFile }
