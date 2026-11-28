# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
class AppError extends Error
  constructor: (message, status = 500, details = null) ->
    super(message)
    @name = 'AppError'
    @status = status
    @details = details
    Error.captureStackTrace(@, @constructor) if Error.captureStackTrace

module.exports = AppError
