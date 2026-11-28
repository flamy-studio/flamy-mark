[Русский](ru/markdown-pipeline.md) · [Index](README.md)

# Markdown pipeline

`markdownCleaner.coffee` uses `unified().use(remarkParse).use(remarkGfm)` to parse Markdown into MDAST. A recursive post-order transformation is followed by a plain-text serializer and optional text filters.

| Option | Effect | Default |
|---|---|---|
| `removeHeaders` | heading becomes paragraph; heading text stays | false |
| `removeFormatting` | unwrap strong, emphasis, delete | false |
| `removeLinks` | unwrap links; labels stay | false |
| `removeCode` | remove fenced and inline code including content | false |
| `removeTables` | remove complete tables | false |
| `removeHTML` | remove raw HTML nodes | false |
| `keepLists` | retain list markers; false flattens list children | true |
| `removeUrls` | remove URL-like tokens starting http(s) or www | false |
| `removeMentionsAndHashtags` | remove whitespace-delimited @/# tokens | false |
| `removeEmoji` | remove selected pictograph ranges and variation selectors | false |
| `removeBrokenChars` | remove U+FFFD | false |
| `normalizeWhitespace` | CRLF, spaces, tabs, NBSP, blank lines and trim | true |

The serializer always emits plain text: heading markup, emphasis delimiters and link destinations are normally absent even with the corresponding remove flags false. `removeHeaders` does not delete heading text; `removeLinks` does not delete labels. Raw HTML is not serialized by the current text extractor even when `removeHTML=false`.

Top-level paragraphs/headings produce extracted text; lists use `- ` or numbered prefixes; code blocks preserve their value when not removed; blockquotes concatenate child text; thematic breaks are skipped. Other nodes use recursive text extraction. Blocks are joined with two newlines. This is not a lossless Markdown serializer: table cells, nested structures, image alt text and ordered-list starting numbers have limited fidelity. Emoji removal is a range heuristic rather than a full grapheme parser. Empty or whitespace-only input is rejected.

Preview is a separate pipeline: remark-parse → remark-gfm → safe link attributes → remark-rehype → rehype-sanitize → rehype-stringify. Raw HTML is not enabled. Allowed external links may receive `target="_blank"` and `rel="nofollow noopener noreferrer"`; sanitizer protocol rules still apply. Remote images may load in the browser. No server-side fetching of links or images is implemented.
