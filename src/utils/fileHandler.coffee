# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
multer = require 'multer'
path = require 'path'
fs = require 'fs'
{ randomUUID } = require 'crypto'
constants = require '../config/constants'
ValidationError = require '../errors/ValidationError'
logger = require '../config/logger'

fs.mkdirSync(constants.FILES.UPLOAD_DIR, { recursive: true, mode: 0o700 })
uploadDir = fs.mkdtempSync(path.join(constants.FILES.UPLOAD_DIR, 'process-'))

storage = multer.diskStorage
  destination: (req, file, cb) -> cb null, uploadDir
  filename: (req, file, cb) -> cb null, randomUUID()

fileFilter = (req, file, cb) ->
  ext = path.extname(file.originalname).toLowerCase()
  if ext in constants.FILES.ALLOWED_EXTENSIONS
    cb null, true
  else
    cb new ValidationError('Invalid file type'), false

parser = multer
  storage: storage
  limits:
    fileSize: constants.FILES.MAX_SIZE
    files: 1
    fields: 16
    parts: 17
    fieldSize: 2097152
    fieldNameSize: 64
  fileFilter: fileFilter

removeFile = (filePath) ->
  return unless filePath?
  try
    fs.unlinkSync(filePath)
  catch err
    logger.warn 'Temporary upload cleanup failed' unless err.code is 'ENOENT'

upload =
  single: (name) ->
    parse = parser.single(name)
    (req, res, next) ->
      cleanup = -> removeFile(req.file?.path)
      res.once 'finish', cleanup
      res.once 'close', cleanup
      parse req, res, (err) ->
        if err? or req.aborted or res.destroyed
          cleanup()
          return next(err) if err? and not res.destroyed
          return
        next()

readAndCleanFile = (filePath) ->
  try
    fs.readFileSync(filePath, 'utf8')
  finally
    removeFile(filePath)

module.exports = { upload, readAndCleanFile }
