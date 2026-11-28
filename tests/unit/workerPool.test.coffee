# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
{ expect } = require 'chai'
workerPool = require '../../src/services/workerPool'

describe 'workerPool lifecycle', ->
  before ->
    process.env.WORKERS_ENABLED = 'true'

  it 'should support idempotent stop and restart without throwing', ->
    workerPool.start()
    await workerPool.stop()
    await workerPool.stop()

    workerPool.start()
    result = await workerPool.runClean('# Title\n\nBody', { removeHeaders: true })
    expect(result).to.have.property 'cleanText'
    expect(result.cleanText).to.include 'Title'
    await workerPool.stop()


  it 'keeps concurrent worker results isolated', ->
    try
      jobs = (workerPool.runClean("# Item #{i}\n\nBody #{i}", {}) for i in [1..5])
      results = await Promise.all(jobs)
      for result, index in results
        expect(result.cleanText).to.include "Body #{index + 1}"
    finally
      await workerPool.stop()
