# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
Joi = require 'joi'
ValidationError = require '../errors/ValidationError'
constants = require '../config/constants'

optionsSchema = Joi.object({
  removeFormatting: Joi.boolean().default(false)
  removeHeaders: Joi.boolean().default(false)
  removeLinks: Joi.boolean().default(false)
  removeCode: Joi.boolean().default(false)
  removeTables: Joi.boolean().default(false)
  removeHTML: Joi.boolean().default(false)
  removeEmoji: Joi.boolean().default(false)
  removeBrokenChars: Joi.boolean().default(false)
  removeUrls: Joi.boolean().default(false)
  removeMentionsAndHashtags: Joi.boolean().default(false)
  normalizeWhitespace: Joi.boolean().default(true)
  keepLists: Joi.boolean().default(true)
}).unknown(false)

jsonConvertSchema = Joi.object({
  markdown: Joi.string().max(constants.LIMITS.MAX_MARKDOWN_SIZE).required()
  options: optionsSchema.default({})
}).unknown(false)

querySchema = Joi.object({
  export: Joi.boolean().truthy('true').falsy('false').default(false)
}).unknown(false)

validateApiConvertQuery = (req, res, next) ->
  { error, value } = querySchema.validate(req.query, { abortEarly: false })
  if error
    details = error.details.map((d) -> d.type).join('; ')
    return next new ValidationError('Invalid query format', details)

  req.query = value
  next()

# Валидация JSON-запроса на конвертацию
validateJsonConvert = (req, res, next) ->
  { error, value } = jsonConvertSchema.validate(req.body, { abortEarly: false })
  if error
    details = error.details.map((d) -> d.type).join('; ')
    return next new ValidationError('Invalid request format', details)
  req.body = value
  next()

# Валидация запроса с загрузкой файла
validateFileConvert = (req, res, next) ->
  unless req.file
    return next new ValidationError('File is required', 'Upload a .md or .markdown file')

  # Разбираем options из поля формы, если передано
  options = {}
  if req.body?.options?
    unless typeof req.body.options is 'string'
      return next new ValidationError('Options must be a JSON string')
    try
      options = JSON.parse(req.body.options)
    catch
      return next new ValidationError('Invalid options format', 'Options must be a valid JSON string')

  { error, value } = optionsSchema.validate(options, { abortEarly: false })
  if error
    details = error.details.map((d) -> d.type).join('; ')
    return next new ValidationError('Invalid options', details)

  req.cleanOptions = value
  next()

# Разбор и валидация опций из web-формы
validateWebConvert = (req, res, next) ->
  markdown = req.body?.markdown ? ''
  unless typeof markdown is 'string'
    return next new ValidationError('Markdown must be a string')
  hasMarkdown = markdown.trim().length > 0
  hasFile = !!req.file

  if hasMarkdown and hasFile
    return next new ValidationError(req.t('ui.errors.sourceConflict'))

  unless hasMarkdown or hasFile
    return next new ValidationError(req.t('ui.errors.sourceRequired'))

  if hasMarkdown and markdown.length > constants.LIMITS.MAX_MARKDOWN_SIZE
    return next new ValidationError('Markdown too large', "Maximum size: 1MB")

  # Чекбоксы формы: присутствует = true, отсутствует = false
  options =
    removeFormatting: req.body.removeFormatting is 'on'
    removeHeaders: req.body.removeHeaders is 'on'
    removeLinks: req.body.removeLinks is 'on'
    removeCode: req.body.removeCode is 'on'
    removeTables: req.body.removeTables is 'on'
    removeHTML: req.body.removeHTML is 'on'
    removeEmoji: req.body.removeEmoji is 'on'
    removeBrokenChars: req.body.removeBrokenChars is 'on'
    removeUrls: req.body.removeUrls is 'on'
    removeMentionsAndHashtags: req.body.removeMentionsAndHashtags is 'on'
    normalizeWhitespace: req.body.normalizeWhitespace is 'on'
    keepLists: req.body.keepLists is 'on'

  req.cleanOptions = options
  req.markdownText = if hasMarkdown then markdown else ''
  next()

# Валидация запроса предпросмотра Markdown (web UI)
validateWebPreview = (req, res, next) ->
  markdown = req.body?.markdown ? ''
  unless typeof markdown is 'string'
    return next new ValidationError('Markdown must be a string')
  hasMarkdown = markdown.trim().length > 0
  hasFile = !!req.file

  if hasMarkdown and hasFile
    return next new ValidationError(req.t('ui.errors.sourceConflict'))

  unless hasMarkdown or hasFile
    return next new ValidationError(req.t('ui.preview.errors.required'))

  if hasMarkdown and markdown.length > constants.LIMITS.MAX_MARKDOWN_SIZE
    return next new ValidationError(req.t('ui.preview.errors.tooLarge'))

  req.previewMarkdown = if hasMarkdown then markdown else ''
  next()

module.exports = { validateApiConvertQuery, validateJsonConvert, validateFileConvert, validateWebConvert, validateWebPreview }
