# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
express = require 'express'
router = express.Router()

{ validateApiConvertQuery, validateJsonConvert, validateFileConvert } = require '../middleware/validation'
{ apiHelmet, apiCors } = require '../middleware/security'
{ upload } = require '../utils/fileHandler'
{ convertJson, convertFile } = require '../controllers/apiController'

isMultipartRequest = (req) ->
  contentType = req.headers['content-type'] or ''
  contentType.toLowerCase().startsWith('multipart/form-data')

# Применяем security middleware для API
router.use apiHelmet
router.use apiCors

# POST /api/v1/convert — единая точка входа (JSON/multipart)
router.post '/v1/convert',
  validateApiConvertQuery,
  (req, res, next) ->
    if isMultipartRequest(req)
      upload.single('file')(req, res, next)
    else
      next()
  ,
  (req, res, next) ->
    if isMultipartRequest(req)
      validateFileConvert(req, res, next)
    else
      validateJsonConvert(req, res, next)
  ,
  (req, res, next) ->
    if isMultipartRequest(req)
      convertFile(req, res, next)
    else
      convertJson(req, res, next)

module.exports = router
