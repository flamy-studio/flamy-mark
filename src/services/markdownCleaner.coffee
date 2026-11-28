# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
{ unified } = require 'unified'
remarkParseModule = require 'remark-parse'
remarkParse = remarkParseModule.default ? remarkParseModule
remarkGfmModule = require 'remark-gfm'
remarkGfm = remarkGfmModule.default ? remarkGfmModule
ParsingError = require '../errors/ParsingError'
logger = require '../config/logger'
constants = require '../config/constants'

nowNs = -> process.hrtime.bigint()
toMs = (startedNs) -> Number(process.hrtime.bigint() - startedNs) / 1e6

shouldLogPerf = (durationMs, thresholdMs) ->
  return false unless constants.PERF?.ENABLED
  return true if durationMs >= thresholdMs
  Math.random() <= (constants.PERF.SAMPLE_RATE ? 0.05)

transformNodeSinglePass = (node, effectiveOptions) ->
  return [] unless node?

  if node.children?
    transformedChildren = []
    for child in node.children
      childResult = transformNodeSinglePass(child, effectiveOptions)
      if Array.isArray(childResult)
        transformedChildren.push(entry) for entry in childResult
    node.children = transformedChildren

  switch node.type
    when 'heading'
      if effectiveOptions.removeHeaders
        return [{ type: 'paragraph', children: node.children or [] }]

    when 'strong', 'emphasis', 'delete'
      if effectiveOptions.removeFormatting
        return node.children or []

    when 'link'
      if effectiveOptions.removeLinks
        return node.children or []

    when 'code', 'inlineCode'
      if effectiveOptions.removeCode
        return []

    when 'table'
      if effectiveOptions.removeTables
        return []

    when 'html'
      if effectiveOptions.removeHTML
        return []

    when 'list'
      unless effectiveOptions.keepLists
        paragraphs = []
        for item in (node.children or [])
          for child in (item.children or [])
            paragraphs.push(child)
        return paragraphs

  [node]

transformAstSinglePass = (ast, effectiveOptions) ->
  ast.children = transformNodeSinglePass({ type: 'root', children: ast.children or [] }, effectiveOptions)[0]?.children or []
  ast

# Удаление emoji и пиктографических символов
removeEmojiFromText = (text) ->
  return '' unless text?
  text
    .replace(/[\u{1F300}-\u{1FAFF}]/gu, '')
    .replace(/[\u{2600}-\u{27BF}]/gu, '')
    .replace(/[\u{FE0E}\u{FE0F}]/gu, '')

# Удаление символов некорректной кодировки (обычно «�»)
removeBrokenCharsFromText = (text) ->
  return '' unless text?
  text.replace(/\uFFFD/g, '')

# Удаление URL в обычном тексте
removeUrlsFromText = (text) ->
  return '' unless text?
  text.replace(/\b(?:https?:\/\/|www\.)\S+/gi, '')

# Удаление @упоминаний и #хэштегов
removeMentionsAndHashtagsFromText = (text) ->
  return '' unless text?
  text.replace(/(^|\s)[@#][\p{L}\p{N}_-]+/gu, '$1')

# Нормализация пробелов и избыточных пустых строк
normalizeWhitespaceText = (text) ->
  return '' unless text?
  text
    .replace(/\r\n/g, '\n')
    .replace(/[\t\u00A0]+/g, ' ')
    .replace(/[ ]{2,}/g, ' ')
    .replace(/\n[ \t]+/g, '\n')
    .replace(/[ \t]+\n/g, '\n')
    .replace(/\n{3,}/g, '\n\n')
    .trim()

# Извлечение чистого текста из узла AST
extractText = (node) ->
  if node.type is 'text' or node.type is 'inlineCode'
    return node.value or ''
  if node.children
    return node.children.map(extractText).join('')
  return ''

# Преобразование AST в чистый текст
astToPlainText = (ast) ->
  lines = []

  for node in ast.children
    switch node.type
      when 'paragraph'
        lines.push extractText(node)
      when 'heading'
        lines.push extractText(node)
      when 'list'
        for item, i in node.children
          prefix = if node.ordered then "#{i + 1}. " else '- '
          text = item.children.map(extractText).join(' ')
          lines.push "#{prefix}#{text}"
      when 'code'
        lines.push node.value if node.value
      when 'blockquote'
        text = node.children.map(extractText).join(' ')
        lines.push text
      when 'thematicBreak'
        # Разделитель намеренно пропускается
      else
        text = extractText(node)
        lines.push text if text

  lines.filter((l) -> l.trim().length > 0).join('\n\n')

###
  Основная функция очистки Markdown.
  @param {string} markdown - исходный Markdown-текст.
  @param {object} options  - набор опций очистки.
  @returns {string} очищенный plain text.
###
clean = (markdown, options = {}) ->
  throw new ParsingError('Markdown input is required') unless markdown?.trim()

  effectiveOptions = Object.assign(
    removeHeaders: false
    removeFormatting: false
    removeLinks: false
    removeCode: false
    removeTables: false
    removeHTML: false
    removeUrls: false
    removeMentionsAndHashtags: false
    removeEmoji: false
    removeBrokenChars: false
    normalizeWhitespace: true
    keepLists: true
  , options)

  try
    totalStartedNs = nowNs()

    parseStartedNs = nowNs()
    processor = unified().use(remarkParse).use(remarkGfm)
    ast = processor.parse(markdown)
    parseMs = toMs(parseStartedNs)

    transformStartedNs = nowNs()
    ast = transformAstSinglePass(ast, effectiveOptions)
    transformMs = toMs(transformStartedNs)

    plainTextStartedNs = nowNs()
    result = astToPlainText(ast)
    plainTextMs = toMs(plainTextStartedNs)

    postProcessStartedNs = nowNs()
    result = removeUrlsFromText(result)                          if effectiveOptions.removeUrls
    result = removeMentionsAndHashtagsFromText(result)           if effectiveOptions.removeMentionsAndHashtags
    result = removeEmojiFromText(result)                         if effectiveOptions.removeEmoji
    result = removeBrokenCharsFromText(result)                   if effectiveOptions.removeBrokenChars
    result = normalizeWhitespaceText(result)                     if effectiveOptions.normalizeWhitespace
    postProcessMs = toMs(postProcessStartedNs)

    totalMs = toMs(totalStartedNs)

    if shouldLogPerf(totalMs, constants.PERF.SLOW_CLEAN_MS)
      logger.info 'markdown_clean_perf',
        totalMs: Number(totalMs.toFixed(3))
        parseMs: Number(parseMs.toFixed(3))
        transformMs: Number(transformMs.toFixed(3))
        plainTextMs: Number(plainTextMs.toFixed(3))
        postProcessMs: Number(postProcessMs.toFixed(3))
        markdownChars: markdown.length
        outputChars: result.length

    logger.debug "Markdown cleaned successfully, output length: #{result.length}"
    result

  catch err
    if err instanceof ParsingError
      throw err
    logger.error 'Error during markdown parsing'
    throw new ParsingError('Failed to parse Markdown')

module.exports = { clean }
