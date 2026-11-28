# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
{ expect } = require 'chai'
request = require 'supertest'
path = require 'path'
fs = require 'fs'
os = require 'os'
app = require '../../src/app'
workerPool = require '../../src/services/workerPool'
constants = require '../../src/config/constants'

describe 'API Integration Tests', ->
  after -> await workerPool.stop()

  describe 'POST /api/v1/convert (JSON)', ->
    it 'should return cleanText for valid request', ->
      request(app)
        .post('/api/v1/convert')
        .send
          markdown: '# Hello\n**world**'
          options:
            removeHeaders: true
            removeFormatting: true
        .expect(200)
        .then (res) ->
          expect(res.headers).to.have.property 'x-request-id'
          expect(res.body).to.have.property 'cleanText'
          expect(res.body).to.have.property 'requestId'
          expect(res.body).to.have.property 'wordCount'
          expect(res.body).to.have.property 'charCount'
          expect(res.body.cleanText).to.include 'Hello'
          expect(res.body.cleanText).to.include 'world'

    it 'should return 400 on empty body', ->
      request(app)
        .post('/api/v1/convert')
        .send({})
        .expect(400)
        .then (res) ->
          expect(res.body).to.have.property 'error'
          expect(res.body.error).to.equal 'ValidationError'
          expect(res.body).to.have.property 'code', 'VALIDATION_ERROR'
          expect(res.body).to.have.property 'requestId'

    it 'should return 400 when markdown is missing', ->
      request(app)
        .post('/api/v1/convert')
        .send({ options: {} })
        .expect(400)
        .then (res) ->
          expect(res.body.error).to.equal 'ValidationError'
          expect(res.body.code).to.equal 'VALIDATION_ERROR'

    it 'should export .txt file when export=true', ->
      request(app)
        .post('/api/v1/convert?export=true')
        .send({ markdown: '# Hello', options: {} })
        .expect(200)
        .expect('Content-Type', /text\/plain/)
        .then (res) ->
          expect(res.text).to.be.a 'string'

    it 'should work with default options (no options field)', ->
      request(app)
        .post('/api/v1/convert')
        .send({ markdown: 'Just text' })
        .expect(200)
        .then (res) ->
          expect(res.body.cleanText).to.equal 'Just text'

    it 'should return 400 for unknown option key in JSON', ->
      request(app)
        .post('/api/v1/convert')
        .send
          markdown: 'text'
          options:
            unknownFlag: true
        .expect(400)
        .then (res) ->
          expect(res.body.error).to.equal 'ValidationError'
          expect(res.body.code).to.equal 'VALIDATION_ERROR'

    it 'should return 400 for invalid export query value', ->
      request(app)
        .post('/api/v1/convert?export=maybe')
        .send({ markdown: 'text' })
        .expect(400)
        .then (res) ->
          expect(res.body.error).to.equal 'ValidationError'
          expect(res.body.code).to.equal 'VALIDATION_ERROR'

    it 'should handle sequential requests without worker startup race', ->
      request(app)
        .post('/api/v1/convert')
        .send({ markdown: '# One\n\nBody', options: { removeHeaders: true } })
        .expect(200)
        .then (res) ->
          expect(res.body.cleanText).to.include 'One'
      .then ->
        request(app)
          .post('/api/v1/convert')
          .send({ markdown: '# Two\n\nBody', options: { removeHeaders: true } })
          .expect(200)
          .then (res) ->
            expect(res.body.cleanText).to.include 'Two'

  describe 'POST /api/v1/convert (file upload)', ->
    tmpFile = null

    before ->
      tmpFile = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'mark-test-')), 'test.md')
      fs.writeFileSync tmpFile, '# Test\n\nHello **world**!'

    after ->
      fs.rmSync(path.dirname(tmpFile), { recursive: true, force: true }) if tmpFile?

    it 'should process uploaded .md file', ->
      request(app)
        .post('/api/v1/convert')
        .attach('file', tmpFile)
        .field('options', JSON.stringify({ removeHeaders: true }))
        .expect(200)
        .then (res) ->
          expect(res.body).to.have.property 'cleanText'
          expect(res.body).to.have.property 'requestId'
          expect(res.body.cleanText).to.include 'world'

    it 'should return 400 when no file uploaded', ->
      request(app)
        .post('/api/v1/convert')
        .field('options', JSON.stringify({}))
        .expect(400)

    it 'should return 400 for invalid multipart options JSON', ->
      request(app)
        .post('/api/v1/convert')
        .attach('file', tmpFile)
        .field('options', '{bad json')
        .expect(400)
        .then (res) ->
          expect(res.body.error).to.equal 'ValidationError'
          expect(res.body.code).to.equal 'VALIDATION_ERROR'

  describe 'Error handling', ->
    it 'should return 404 for unknown routes', ->
      request(app)
        .get('/api/v1/nonexistent')
        .expect(404)
        .then (res) ->
          expect(res.body).to.have.property 'error'

  describe 'Web routes', ->
    it 'should return 200 for GET /', ->
      request(app)
        .get('/')
        .expect(200)
        .expect('Content-Type', /html/)
        .then (res) ->
          expect(res.text).to.include 'Clean Markdown to Text'
          expect(res.text).to.not.include 'ui.hero.title'
          expect(res.text).to.not.include 'ui.input.label'

    it 'should support ?lang=ru', ->
      request(app)
        .get('/?lang=ru')
        .expect(200)
        .then (res) ->
          expect(res.text).to.include 'lang="ru"'
          expect(res.text).to.include 'Markdown в чистый текст'
          expect(res.text).to.not.include 'ui.hero.title'
          expect(res.text).to.not.include 'ui.input.label'
