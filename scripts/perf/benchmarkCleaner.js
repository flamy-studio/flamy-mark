#!/usr/bin/env node
/* SPDX-License-Identifier: MPL-2.0 */

require('coffeescript/register')
const fs = require('fs')
const path = require('path')

const { clean } = require('../../src/services/markdownCleaner.coffee')
const workerPool = require('../../src/services/workerPool.coffee')

const distWorkerPath = path.join(process.cwd(), 'dist', 'workers', 'markdownWorker.js')
const hasBuiltWorker = fs.existsSync(distWorkerPath)

const options = {
  removeHeaders: true,
  removeFormatting: true,
  removeLinks: true,
  removeCode: true,
  removeTables: true,
  removeHTML: true,
  removeUrls: true,
  removeMentionsAndHashtags: true,
  removeEmoji: true,
  removeBrokenChars: true,
  normalizeWhitespace: true,
  keepLists: false
}

const loops = Number(process.env.PERF_LOOPS || 20)
const blocks = String(process.env.PERF_BLOCKS || '200,800,1600')
  .split(',')
  .map((v) => Number(v.trim()))
  .filter((v) => Number.isFinite(v) && v > 0)

function makeMarkdown(n) {
  let out = ''
  for (let i = 0; i < n; i += 1) {
    out += `# H${i}\n\nText **bold** [link](https://x.com/${i}) 😀 @u${i} #tag\n\n- a\n- b\n\n`
  }
  return out
}

function avgMs(fn, count) {
  const t0 = process.hrtime.bigint()
  for (let i = 0; i < count; i += 1) fn()
  return Number(process.hrtime.bigint() - t0) / 1e6 / count
}

async function avgMsAsync(fn, count) {
  const t0 = process.hrtime.bigint()
  for (let i = 0; i < count; i += 1) await fn()
  return Number(process.hrtime.bigint() - t0) / 1e6 / count
}

async function run() {
  const result = []

  for (const size of blocks) {
    const markdown = makeMarkdown(size)

    const directAvgMs = avgMs(() => clean(markdown, options), loops)
    const entry = {
      blocks: size,
      chars: markdown.length,
      loops,
      directAvgMs: Number(directAvgMs.toFixed(3))
    }

    if (hasBuiltWorker) {
      workerPool.start()
      const workerAvgMs = await avgMsAsync(() => workerPool.runClean(markdown, options), loops)
      await workerPool.stop()

      entry.workerAvgMs = Number(workerAvgMs.toFixed(3))
      entry.workerOverheadMs = Number((workerAvgMs - directAvgMs).toFixed(3))
    } else {
      entry.worker = 'skipped (build dist first: npm run build)'
    }

    result.push(entry)
  }

  console.log(JSON.stringify({
    type: 'markdown-cleaner-benchmark',
    ts: new Date().toISOString(),
    hasBuiltWorker,
    result
  }, null, 2))
}

run().catch((err) => {
  console.error(err)
  process.exit(1)
})
