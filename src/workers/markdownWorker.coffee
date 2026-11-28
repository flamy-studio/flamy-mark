# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
{ parentPort } = require 'worker_threads'
cleaner = require '../services/markdownCleaner'
markdownPreview = require '../services/markdownPreview'

unless parentPort?
  throw new Error('markdownWorker must run inside worker_threads')

parentPort.on 'message', (job) ->
  { id, type, markdown, options } = job or {}

  try
    unless id?
      throw new Error('Job id is required')

    unless markdown?
      throw new Error('Markdown payload is required')

    switch type
      when 'clean'
        cleanText = cleaner.clean(markdown, options or {})
        parentPort.postMessage
          id: id
          ok: true
          result:
            cleanText: cleanText

      when 'preview'
        previewHtml = await markdownPreview.render(markdown)
        parentPort.postMessage
          id: id
          ok: true
          result:
            previewHtml: previewHtml

      else
        throw new Error("Unsupported job type: #{type}")

  catch err
    parentPort.postMessage
      id: id
      ok: false
      error:
        name: err.name or 'Error'
        message: err.message or 'Worker job failed'
        status: err.status or null
        code: err.code or null
        details: err.details or null
