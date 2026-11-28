# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
AppError = require './AppError'

class ParsingError extends AppError
  constructor: (message, details = null) ->
    super(message, 422, details)
    @name = 'ParsingError'

module.exports = ParsingError
