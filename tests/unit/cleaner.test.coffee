# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
{ expect } = require 'chai'
{ clean } = require '../../src/services/markdownCleaner'

describe 'markdownCleaner', ->

  describe 'removeHeaders', ->
    it 'should convert heading to plain text', ->
      result = clean('# Hello World', { removeHeaders: true })
      expect(result).to.equal 'Hello World'

    it 'should handle all heading levels', ->
      md = '# H1\n## H2\n### H3'
      result = clean(md, { removeHeaders: true })
      expect(result).to.not.include '#'
      expect(result).to.include 'H1'
      expect(result).to.include 'H2'

  describe 'removeFormatting', ->
    it 'should remove bold formatting', ->
      result = clean('This is **bold** text', { removeFormatting: true })
      expect(result).to.equal 'This is bold text'

    it 'should remove italic formatting', ->
      result = clean('This is _italic_ text', { removeFormatting: true })
      expect(result).to.equal 'This is italic text'

    it 'should remove combined formatting', ->
      result = clean('**Bold** and _italic_ text', { removeFormatting: true })
      expect(result).to.not.include '**'
      expect(result).to.not.include '_'

  describe 'removeLinks', ->
    it 'should keep link text, remove URL', ->
      result = clean('[Click here](https://example.com)', { removeLinks: true })
      expect(result).to.equal 'Click here'
      expect(result).to.not.include 'https'

    it 'should handle link inside bold', ->
      result = clean('**[bold link](https://x.com)**', { removeLinks: true, removeFormatting: true })
      expect(result).to.equal 'bold link'

  describe 'removeCode', ->
    it 'should remove fenced code blocks', ->
      md = 'Text\n\n```js\nconsole.log("hi")\n```\n\nAfter'
      result = clean(md, { removeCode: true })
      expect(result).to.not.include 'console.log'
      expect(result).to.include 'Text'
      expect(result).to.include 'After'

    it 'should remove inline code', ->
      result = clean('Use `npm install` to install', { removeCode: true })
      expect(result).to.not.include '`'
      expect(result).to.not.include 'npm install'

  describe 'removeTables', ->
    it 'should remove markdown tables', ->
      md = '| Col1 | Col2 |\n|------|------|\n| a | b |'
      result = clean(md, { removeTables: true })
      expect(result.trim()).to.equal ''

  describe 'keepLists', ->
    it 'should preserve list markers when keepLists is true', ->
      md = '- Item one\n- Item two\n- Item three'
      result = clean(md, { keepLists: true })
      expect(result).to.include '- Item one'

    it 'should remove list markers when keepLists is false', ->
      md = '- Item one\n- Item two'
      result = clean(md, { keepLists: false })
      expect(result).to.not.include '- '
      expect(result).to.include 'Item one'

  describe 'mixed scenarios', ->
    it 'should handle all options together', ->
      md = '# Title\n\n**Bold** and [link](https://x.com)\n\n- List item\n\n```code```'
      result = clean md,
        removeHeaders: true
        removeFormatting: true
        removeLinks: true
        removeCode: true
        keepLists: true
      expect(result).to.not.include '#'
      expect(result).to.not.include '**'
      expect(result).to.not.include 'https'
      expect(result).to.include 'Title'
      expect(result).to.include 'Bold'

    it 'should preserve semantic output for nested formatting + links when removing both', ->
      md = 'Start **very [important _link_](https://example.com)** end'
      result = clean md,
        removeFormatting: true
        removeLinks: true
      expect(result).to.equal 'Start very important link end'

    it 'should flatten nested lists to plain text paragraphs when keepLists is false', ->
      md = '- Parent\n  - Child A\n  - Child B'
      result = clean(md, { keepLists: false, normalizeWhitespace: true })
      expect(result).to.include 'Parent'
      expect(result).to.include 'Child A'
      expect(result).to.include 'Child B'
      expect(result).to.not.include '- '

  describe 'new filters', ->
    it 'should remove emoji symbols when removeEmoji is true', ->
      result = clean('Hello 👋 world 🔥', { removeEmoji: true, normalizeWhitespace: true })
      expect(result).to.equal 'Hello world'

    it 'should remove broken encoding symbols when removeBrokenChars is true', ->
      result = clean('Bad �� text � remains?', { removeBrokenChars: true, normalizeWhitespace: true })
      expect(result).to.equal 'Bad text remains?'

    it 'should keep broken encoding symbols when removeBrokenChars is false', ->
      result = clean('Bad �� text', { removeBrokenChars: false, normalizeWhitespace: true })
      expect(result).to.include '�'

    it 'should remove plain URLs when removeUrls is true', ->
      result = clean('Visit https://example.com and www.test.dev now', { removeUrls: true, normalizeWhitespace: true })
      expect(result).to.equal 'Visit and now'

    it 'should remove mentions and hashtags when enabled', ->
      result = clean('Ping @alex and track #release_today', { removeMentionsAndHashtags: true, normalizeWhitespace: true })
      expect(result).to.equal 'Ping and track'

    it 'should normalize extra spaces and empty lines by default', ->
      result = clean('Line 1\n\n\nLine 2    with   extra   spaces', {})
      expect(result).to.equal 'Line 1\n\nLine 2 with extra spaces'

    it 'should keep whitespace untouched when normalizeWhitespace is false', ->
      result = clean('Line 1\n\n\nLine 2    with   extra   spaces', { normalizeWhitespace: false })
      expect(result).to.include '    '

  describe 'edge cases', ->
    it 'should throw on empty input', ->
      expect(-> clean('')).to.throw()
      expect(-> clean(null)).to.throw()

    it 'should handle plain text without any markdown', ->
      result = clean('Just plain text here.', {})
      expect(result).to.equal 'Just plain text here.'

    it 'should handle escaped characters', ->
      result = clean('Price is \\$100 today', {})
      expect(result).to.include '$100'
