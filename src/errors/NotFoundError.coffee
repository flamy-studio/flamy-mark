# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
AppError = require './AppError'

class NotFoundError extends AppError
  constructor: (message = 'Resource not found') ->
    super(message, 404)
    @name = 'NotFoundError'
    @code = 'NOT_FOUND'

module.exports = NotFoundError
