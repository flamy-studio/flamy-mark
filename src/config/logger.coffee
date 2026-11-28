# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
winston = require 'winston'
path = require 'path'
constants = require './constants'

# Гарантируем наличие директории для логов
fs = require 'fs'
logDir = constants.LOGGING.DIR
fs.mkdirSync(logDir, { recursive: true }) unless fs.existsSync(logDir)

logFormat = winston.format.combine(
  winston.format.timestamp({ format: 'YYYY-MM-DD HH:mm:ss' })
  winston.format.errors({ stack: true })
  winston.format.json()
)

consoleFormat = winston.format.combine(
  winston.format.timestamp({ format: 'YYYY-MM-DD HH:mm:ss' })
  winston.format.errors({ stack: true })
  winston.format.json()
)

transports = [
  new winston.transports.Console
    format: consoleFormat
    level: constants.LOGGING.LEVEL

  new winston.transports.File
    filename: path.join(logDir, 'mark.log')
    level: constants.LOGGING.LEVEL
    format: logFormat
    maxsize: 10485760
    maxFiles: 5
]

logger = winston.createLogger
  level: constants.LOGGING.LEVEL
  transports: transports
  exitOnError: false

module.exports = logger
