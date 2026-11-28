# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
express = require 'express'
router = express.Router()

{ upload } = require '../utils/fileHandler'
{ validateWebConvert, validateWebPreview } = require '../middleware/validation'
{ index, policyPage, apiDocsPage, previewPage, renderPreview, convertText, download, fullResult } = require '../controllers/webController'

# Технический endpoint Chrome DevTools, чтобы исключить лишние 404 в production
router.get '/.well-known/appspecific/com.chrome.devtools.json', (req, res) ->
  res.status(204).end()

resultStore = require '../services/resultStore'
router.get '/healthz', (req, res) -> res.status(200).json { status: 'ok' }
router.get '/readyz', (req, res) ->
  ready = resultStore.isReady()
  res.status(if ready then 200 else 503).json { status: if ready then 'ready' else 'unavailable' }

# GET / — главная страница
router.get '/', index

# GET /policy — страница политики
router.get '/policy', policyPage

# GET /api-docs — страница документации API
router.get '/api-docs', apiDocsPage

# GET /preview — страница предпросмотра Markdown
router.get '/preview', previewPage

# POST /preview — рендер предпросмотра Markdown
router.post '/preview',
  upload.single('file'),
  validateWebPreview,
  renderPreview

# POST /convert — единая обработка textarea и файла
router.post '/convert',
  upload.single('file'),
  validateWebConvert,
  convertText

# GET /download/:id — скачивание .txt по идентификатору результата
router.get '/download/:id', download

# GET /result/:id/full — полный очищенный текст для ленивой загрузки в UI
router.get '/result/:id/full', fullResult

module.exports = router
