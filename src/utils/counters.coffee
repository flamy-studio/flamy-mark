# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
# Подсчет количества слов в тексте
countWords = (text) ->
  return 0 unless text?.trim()
  text.trim().split(/\s+/).filter((w) -> w.length > 0).length

# Подсчет количества символов в тексте
countChars = (text) ->
  return 0 unless text
  text.length

# Формирование агрегированной статистики
buildStats = (text) ->
  wordCount: countWords(text)
  charCount: countChars(text)

module.exports = { countWords, countChars, buildStats }
