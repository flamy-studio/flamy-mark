# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
{ unified } = require 'unified'
remarkParseModule = require 'remark-parse'
remarkParse = remarkParseModule.default ? remarkParseModule
remarkGfmModule = require 'remark-gfm'
remarkGfm = remarkGfmModule.default ? remarkGfmModule
remarkRehypeModule = require 'remark-rehype'
remarkRehype = remarkRehypeModule.default ? remarkRehypeModule
rehypeSanitizeModule = require 'rehype-sanitize'
rehypeSanitize = rehypeSanitizeModule.default ? rehypeSanitizeModule
defaultSchema = rehypeSanitizeModule.defaultSchema ? rehypeSanitize.defaultSchema
rehypeStringifyModule = require 'rehype-stringify'
rehypeStringify = rehypeStringifyModule.default ? rehypeStringifyModule
{ visit } = require 'unist-util-visit'

ParsingError = require '../errors/ParsingError'
logger = require '../config/logger'

addSafeLinkAttributes = (ast) ->
  visit ast, 'link', (node) ->
    href = String(node?.url or '')
    isExternal = /^(https?:)?\/\//i.test(href)
    return unless isExternal

    node.data ?= {}
    node.data.hProperties ?= {}
    node.data.hProperties.target = '_blank'
    node.data.hProperties.rel = 'nofollow noopener noreferrer'

  ast

sanitizeSchema = Object.assign {}, defaultSchema,
  attributes: Object.assign {}, defaultSchema.attributes,
    a: ((defaultSchema.attributes?.a) or []).concat([
      ['target', /^(_blank|_self)$/]
      ['rel', /^(nofollow\s+noopener\s+noreferrer|noopener\s+noreferrer)$/]
    ])
    code: ((defaultSchema.attributes?.code) or []).concat([
      ['className']
    ])

render = (markdown) ->
  throw new ParsingError('Markdown input is required') unless markdown?.trim()

  try
    processor = unified()
      .use(remarkParse)
      .use(remarkGfm)
      .use(-> addSafeLinkAttributes)
      .use(remarkRehype)
      .use(rehypeSanitize, sanitizeSchema)
      .use(rehypeStringify)

    rendered = await processor.process(markdown)
    html = String(rendered)
    logger.debug "Markdown preview rendered successfully, html length: #{html.length}"
    html
  catch err
    if err instanceof ParsingError
      throw err
    logger.error 'Error during markdown preview rendering'
    throw new ParsingError('Failed to render Markdown preview')

module.exports = { render }
