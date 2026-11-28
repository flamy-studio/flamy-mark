# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
cleaner = require '../services/markdownCleaner'
markdownPreview = require '../services/markdownPreview'
workerPool = require '../services/workerPool'
{ buildStats } = require '../utils/counters'
{ readAndCleanFile } = require '../utils/fileHandler'
resultStore = require '../services/resultStore'
constants = require '../config/constants'
logger = require '../config/logger'

normalizeSiteUrl = (siteUrl) ->
  String(siteUrl or '').replace(/\/+$/, '')

buildFaqStructuredData = (req) ->
  return null unless req.path is '/'

  faqItems = req.t('ui.seoSection.faq.items', returnObjects: true)
  return null unless Array.isArray(faqItems)

  mainEntity = faqItems
    .filter (item) -> item?.q and item?.a
    .map (item) ->
      '@type': 'Question'
      name: item.q
      acceptedAnswer:
        '@type': 'Answer'
        text: item.a

  return null unless mainEntity.length

  {
    '@context': 'https://schema.org'
    '@type': 'FAQPage'
    inLanguage: req.lang
    mainEntity: mainEntity
  }

buildSeo = (req, pageKey) ->
  siteUrl = normalizeSiteUrl(constants.SEO.SITE_URL)
  canonicalUrl = "#{siteUrl}#{req.path}?lang=#{req.lang}"
  ogImageUrl = "#{siteUrl}/og.png"

  robots = if pageKey is 'preview' then 'noindex,follow' else 'index,follow'

  title = req.t("ui.seo.pages.#{pageKey}.title")
  description = req.t("ui.seo.pages.#{pageKey}.description")

  organizationData =
    '@context': 'https://schema.org'
    '@type': 'Organization'
    name: 'Flamy Studio'
    url: 'https://flamy.studio'

  websiteData =
    '@context': 'https://schema.org'
    '@type': 'WebSite'
    name: "Flamy Mark's"
    url: siteUrl
    inLanguage: ['en', 'ru']
    publisher:
      '@type': 'Organization'
      name: 'Flamy Studio'
      url: 'https://flamy.studio'

  appData =
    '@context': 'https://schema.org'
    '@type': 'WebApplication'
    name: "Flamy Mark's"
    url: canonicalUrl
    applicationCategory: 'UtilitiesApplication'
    operatingSystem: 'Web'
    inLanguage: req.lang
    description: description
    creator:
      '@type': 'Organization'
      name: 'Flamy Studio'
      url: 'https://flamy.studio'
    publisher:
      '@type': 'Organization'
      name: 'Flamy Studio'
      url: 'https://flamy.studio'
    isPartOf:
      '@type': 'WebSite'
      name: 'Flamy Studio'
      url: 'https://flamy.studio'

  structuredData = [organizationData, websiteData, appData]
  faqData = buildFaqStructuredData(req)
  structuredData.push(faqData) if faqData?

  title: title
  description: description
  robots: robots
  canonicalUrl: canonicalUrl
  alternateUrls:
    en: "#{siteUrl}#{req.path}?lang=en"
    ru: "#{siteUrl}#{req.path}?lang=ru"
    xDefault: "#{siteUrl}#{req.path}?lang=en"
  og:
    type: 'website'
    title: title
    description: description
    url: canonicalUrl
    image: ogImageUrl
    imageWidth: 1200
    imageHeight: 630
    imageType: 'image/png'
    imageAlt: title
    siteName: "Flamy Mark's"
    locale: if req.lang is 'ru' then 'ru_RU' else 'en_US'
    localeAlternate: if req.lang is 'ru' then 'en_US' else 'ru_RU'
  twitter:
    card: 'summary_large_image'
    title: title
    description: description
    image: ogImageUrl
    imageAlt: title
  structuredData: structuredData

runClean = (markdown, options) ->
  if constants.WORKERS.ENABLED
    result = await workerPool.runClean(markdown, options)
    result.cleanText
  else
    cleaner.clean(markdown, options)

runPreview = (markdown) ->
  if constants.WORKERS.ENABLED
    result = await workerPool.runPreview(markdown)
    result.previewHtml
  else
    markdownPreview.render(markdown)

# GET / — главная страница
index = (req, res) ->
  res.render 'pages/index',
    result: null
    error: null
    seo: buildSeo(req, 'home')

# GET /policy — политика конфиденциальности
policyPage = (req, res) ->
  res.render 'pages/policy',
    seo: buildSeo(req, 'policy')

# GET /api-docs — документация API
apiDocsPage = (req, res) ->
  res.render 'pages/api-docs',
    seo: buildSeo(req, 'apiDocs')
    apiLimits:
      windowSeconds: Math.round(constants.RATE_LIMIT.WINDOW / 1000)
      jsonMax: constants.RATE_LIMIT.JSON_MAX
      uploadMax: constants.RATE_LIMIT.UPLOAD_MAX

# GET /preview — страница предпросмотра Markdown
previewPage = (req, res) ->
  res.render 'pages/preview',
    error: null
    previewHtml: ''
    sourceMarkdown: ''
    status: 200
    seo: buildSeo(req, 'preview')

# POST /preview — рендер предпросмотра
renderPreview = (req, res, next) ->
  try
    markdown = req.previewMarkdown

    if req.file?
      logger.info 'Web preview from file'
      markdown = readAndCleanFile(req.file.path)
    else
      logger.info "Web preview from textarea, lang: #{req.lang}"

    previewHtml = await runPreview(markdown)

    res.render 'pages/preview',
      error: null
      previewHtml: previewHtml
      sourceMarkdown: markdown
      status: 200
      seo: buildSeo(req, 'preview')
  catch err
    next err

# POST /convert — очистка текста из формы или файла
convertText = (req, res, next) ->
  try
    markdown = null
    options = req.cleanOptions

    if req.file?
      logger.info 'Web convert from file'
      markdown = readAndCleanFile(req.file.path)
    else
      logger.info "Web convert from textarea, lang: #{req.lang}"
      markdown = req.markdownText

    cleanText = await runClean(markdown, options)
    stats = buildStats(cleanText)
    resultId = await resultStore.saveResult(cleanText, { lang: req.lang })
    isLargeResult = cleanText.length >= constants.RESULT_CACHE.LARGE_THRESHOLD_CHARS
    previewText = if isLargeResult then cleanText.slice(0, constants.RESULT_CACHE.PREVIEW_CHARS) else cleanText

    res.render 'fragments/result',
      layout: false
      cleanText: previewText
      isLargeResult: isLargeResult
      resultId: resultId
      wordCount: stats.wordCount
      charCount: stats.charCount
      lang: req.lang

  catch err
    next err

# GET /download/:id — выдача результата в формате .txt
download = (req, res, next) ->
  try
    text = await resultStore.getResultText(req.params.id)
    res.setHeader 'Content-Type', 'text/plain; charset=utf-8'
    res.setHeader 'Content-Disposition', 'attachment; filename="cleaned.txt"'
    res.send text
  catch err
    next err

# GET /result/:id/full — выдача полного текста для ленивой подгрузки
fullResult = (req, res, next) ->
  try
    text = await resultStore.getResultText(req.params.id)
    res.json
      cleanText: text
  catch err
    next err

module.exports = { index, policyPage, apiDocsPage, previewPage, renderPreview, convertText, download, fullResult }
