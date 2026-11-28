# SPDX-License-Identifier: MPL-2.0
{ expect } = require 'chai'
request = require 'supertest'
fs = require 'fs'
path = require 'path'
app = require '../../src/app'
workerPool = require '../../src/services/workerPool'
constants = require '../../src/config/constants'

uploadFiles = ->
  dirs = fs.readdirSync(constants.FILES.UPLOAD_DIR, { withFileTypes: true })
  dirs.filter((entry) -> entry.isDirectory() and entry.name.startsWith('process-')).reduce(((sum, entry) -> sum + fs.readdirSync(path.join(constants.FILES.UPLOAD_DIR, entry.name)).length), 0)

describe 'HTTP hardening', ->
  after -> await workerPool.stop()

  it 'rejects malformed JSON without echoing submitted content', ->
    res = await request(app).post('/api/v1/convert').set('Content-Type', 'application/json').send('{"private-marker":').expect(400)
    expect(res.body.code).to.equal 'VALIDATION_ERROR'
    expect(res.text).to.not.include 'private-marker'
    expect(res.headers['x-request-id']).to.be.a 'string'
    expect(res.headers['cache-control']).to.equal 'no-store'

  it 'rejects duplicate web text fields without 500', ->
    await request(app).post('/preview').type('form').send('markdown=one&markdown=two').expect(400)

  it 'cleans up rejected multipart uploads', ->
    beforeCount = uploadFiles()
    await request(app).post('/api/v1/convert').attach('file', Buffer.from('test'), 'test.md').field('options', '{invalid').expect(400)
    expect(uploadFiles()).to.equal beforeCount

  it 'rejects conflicting sources and cleans up uploaded files', ->
    beforeCount = uploadFiles()
    await request(app).post('/preview').attach('file', Buffer.from('test'), 'test.md').field('markdown', 'duplicate').expect(400)
    expect(uploadFiles()).to.equal beforeCount

  it 'exposes liveness and reports unavailable Redis as not ready', ->
    await request(app).get('/healthz').expect(200)
    await request(app).get('/readyz').expect(503)

  it 'does not expose invalid result identifiers', ->
    await request(app).get('/result/not-a-uuid/full').expect(404)

  it 'sanitizes Markdown preview HTML', ->
    res = await request(app).post('/preview').type('form').send({markdown: '<script>alert(123)</script>\n\n[bad](javascript:alert(456))'}).expect(200)
    expect(res.text).to.not.include '<script>alert(123)</script>'
    expect(res.text).to.not.include 'href="javascript:'
