# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
AppError = require './AppError'

class ValidationError extends AppError
  constructor: (message, details = null) ->
    super(message, 400, details)
    @name = 'ValidationError'
    @code = 'VALIDATION_ERROR'

module.exports = ValidationError
