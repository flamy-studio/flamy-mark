[English](../markdown-pipeline.md) · [Оглавление](README.md)

# Markdown pipeline

## Общая схема

Plain-text conversion реализована в `src/services/markdownCleaner.coffee`.

```mermaid
flowchart LR
    MD[Markdown string] --> PARSE[remark-parse + remark-gfm]
    PARSE --> AST[MDAST]
    AST --> TRANSFORM[Single-pass AST transform]
    TRANSFORM --> TEXT[AST -> plain text]
    TEXT --> POST[Post-processing filters]
    POST --> OUT[Plain text]
```

Parser создаётся как:

```coffee
unified().use(remarkParse).use(remarkGfm)
```

То есть поддерживается синтаксис GFM, включая таблицы, strikethrough, autolinks и task-list AST semantics, насколько их предоставляет `remark-gfm`.

## Single-pass AST transform

`transformNodeSinglePass()` сначала рекурсивно преобразует children, затем обрабатывает текущий node.

Правила:

| Option | AST behavior |
|---|---|
| `removeHeaders` | `heading` заменяется на `paragraph`, текст сохраняется |
| `removeFormatting` | `strong`, `emphasis`, `delete` разворачиваются в children |
| `removeLinks` | `link` разворачивается в children; label сохраняется |
| `removeCode` | `code` и `inlineCode` удаляются вместе с содержимым |
| `removeTables` | `table` удаляется целиком |
| `removeHTML` | `html` node удаляется |
| `keepLists=false` | `list` разворачивается в дочерние paragraph-like nodes без markers |

После transform дерево переводится в plain text собственной функцией `astToPlainText()`.

## Важная семантика plain-text результата

Финальный serializer не возвращает Markdown markup. Поэтому некоторые AST options в текущей реализации меняют структуру AST, но не обязательно заметный plain-text результат:

- заголовок в любом случае выводится как его текст без `#`;
- emphasis/strong в любом случае выводятся как текст без `*`/`_`;
- link в любом случае выводится как label без Markdown URL syntax.

Иными словами, `removeHeaders`, `removeFormatting` и `removeLinks` полезны как explicit transform contract, но визуальная разница в plain-text output для типичных узлов может отсутствовать.

`removeHeaders=true` **не удаляет текст заголовка**. Он убирает heading semantics, превращая node в paragraph.

`removeLinks=true` **не удаляет label ссылки**. Он сохраняет дочерний текст link node.

`removeCode=true`, напротив, удаляет содержимое code/inlineCode полностью.

`removeHTML=false` также не означает, что raw HTML будет воспроизведён в plain-text output: текущий `extractText()` не возвращает `html.value`, поэтому standalone HTML nodes фактически не сериализуются в результат и без этой опции.

## AST → plain text

`astToPlainText()` имеет явную обработку:

- `paragraph` → text;
- `heading` → text;
- `list` → строки с `- ` или `N. `;
- `code` → raw code value;
- `blockquote` → text;
- `thematicBreak` → пропускается;
- прочие узлы → recursive text extraction.

Блоки объединяются через две перевода строки (`\n\n`).

## Post-processing filters

После AST serialization могут применяться строковые фильтры:

### `removeUrls`

Удаляет фрагменты, совпадающие с:

```regex
\b(?:https?:\/\/|www\.)\S+
```

Это text-level filter, не URL parser.

### `removeMentionsAndHashtags`

Удаляет tokens вида `@name` и `#tag` после начала строки или whitespace. В разрешённых символах — Unicode letters, digits, `_` и `-`.

### `removeEmoji`

Удаляет диапазоны:

- U+1F300–U+1FAFF;
- U+2600–U+27BF;
- variation selectors U+FE0E/U+FE0F.

Это диапазонная эвристика, а не полноценная Unicode Emoji sequence parser.

### `removeBrokenChars`

Удаляет replacement character `U+FFFD` (`�`).

### `normalizeWhitespace`

По умолчанию включён и:

- приводит CRLF к LF;
- заменяет tabs/NBSP на обычный space;
- схлопывает повторные spaces;
- удаляет whitespace по краям строк;
- ограничивает серии blank lines максимум одной пустой строкой;
- выполняет `trim()`.

## Default options

Cleaner defaults:

```json
{
  "removeHeaders": false,
  "removeFormatting": false,
  "removeLinks": false,
  "removeCode": false,
  "removeTables": false,
  "removeHTML": false,
  "removeUrls": false,
  "removeMentionsAndHashtags": false,
  "removeEmoji": false,
  "removeBrokenChars": false,
  "normalizeWhitespace": true,
  "keepLists": true
}
```

Joi schema API использует тот же набор defaults.

## Input contract

`clean()` отклоняет `null`, empty string и whitespace-only input через `ParsingError('Markdown input is required')`.

API дополнительно ограничивает JSON Markdown значением `MAX_MARKDOWN_SIZE = 1048576`.

## Preview pipeline

Preview — отдельный сервис `src/services/markdownPreview.coffee`:

```mermaid
flowchart LR
    MD[Markdown] --> RP[remark-parse]
    RP --> GFM[remark-gfm]
    GFM --> LINK[add external link attrs]
    LINK --> RH[remark-rehype]
    RH --> SAN[rehype-sanitize]
    SAN --> STR[rehype-stringify]
    STR --> HTML[Sanitized HTML]
```

Для external links добавляются:

```text
target="_blank"
rel="nofollow noopener noreferrer"
```

Затем HTML проходит `rehype-sanitize` с расширенной schema для `target`, `rel` и `code.className`.
