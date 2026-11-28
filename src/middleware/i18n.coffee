# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
i18next = require 'i18next'
Backend = require 'i18next-fs-backend'
path = require 'path'
constants = require '../config/constants'
logger = require '../config/logger'

buildLangUrl = (req, targetLang) ->
  params = new URLSearchParams()

  for own key, value of (req.query or {})
    continue if key is 'lang'
    continue unless value?

    if Array.isArray(value)
      for item in value when item?
        params.append key, String(item)
    else
      params.set key, String(value)

  params.set 'lang', targetLang
  query = params.toString()
  "#{req.path}#{if query then '?' + query else ''}"

CRITICAL_I18N_KEYS = [
  'ui.title'
  'ui.hero.title'
  'ui.input.label'
  'ui.options.label'
  'ui.buttons.clean'
  'ui.result.empty'
]

# РРЅРёС†РёР°Р»РёР·Р°С†РёСЏ i18next
i18next
  .use(Backend)
  .init
    backend:
      loadPath: path.join(process.cwd(), 'locales/{{lng}}.yml')
      addPath: path.join(process.cwd(), 'locales/{{lng}}.missing.yml')
    initAsync: false
    lng: constants.I18N.DEFAULT_LANG
    preload: constants.I18N.SUPPORTED_LANGS
    fallbackLng: 'en'
    supportedLngs: constants.I18N.SUPPORTED_LANGS
    defaultNS: 'translation'
    ns: ['translation']
    interpolation:
      escapeValue: false
    saveMissing: false
    missingKeyNoValueFallbackToKey: true
  , (err) ->
    if err
      logger.error "i18next init error: #{err}"
    else
      for lng in constants.I18N.SUPPORTED_LANGS
        for key in CRITICAL_I18N_KEYS
          translated = i18next.getResource(lng, 'translation', key)
          if not translated?
            message = "Missing i18n key '#{key}' for '#{lng}'"
            if constants.NODE_ENV is 'production'
              logger.error message
              throw new Error(message)
            else
              logger.warn message
      logger.info "i18next initialized"

# Middleware: РѕРїСЂРµРґРµР»СЏРµРј СЏР·С‹Рє РїРѕ query-РїР°СЂР°РјРµС‚СЂСѓ РёР»Рё Accept-Language
i18nMiddleware = (req, res, next) ->
  lang = req.query.lang or
    (req.headers['accept-language']?.split(',')[0]?.split('-')[0]) or
    constants.I18N.DEFAULT_LANG

  lang = 'en' unless lang in constants.I18N.SUPPORTED_LANGS

  req.lang = lang
  req.t = (key, opts = {}) -> i18next.t(key, Object.assign({}, opts, { lng: lang }))
  res.locals.t = req.t
  res.locals.lang = lang
  res.locals.langSwitchUrls =
    en: buildLangUrl(req, 'en')
    ru: buildLangUrl(req, 'ru')
  next()

module.exports = { i18nMiddleware, i18next }
