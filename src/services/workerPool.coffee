# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
path = require 'path'
{ Worker } = require 'worker_threads'

constants = require '../config/constants'
logger = require '../config/logger'
AppError = require '../errors/AppError'

workerScript = path.join(process.cwd(), 'dist', 'workers', 'markdownWorker.js')

workers = []
idleWorkers = []
queue = []
activeJobs = new Map()
jobSeq = 0
isStarted = false
isShuttingDown = false
stopPromise = null

nextJobId = ->
  jobSeq += 1
  "job-#{Date.now()}-#{jobSeq}"

ensureStarted = ->
  throw new AppError('Worker pool is not started', 503) unless isStarted
  throw new AppError('Worker pool is shutting down', 503) if isShuttingDown

shouldLogPerf = (durationMs, thresholdMs) ->
  return false unless constants.PERF?.ENABLED
  return true if durationMs >= thresholdMs
  Math.random() <= (constants.PERF.SAMPLE_RATE ? 0.05)

isWorkerManaged = (worker) -> workers.includes(worker)

setWorkerIdle = (worker) ->
  return unless isWorkerManaged(worker)
  return if idleWorkers.includes(worker)
  idleWorkers.push(worker)

removeWorker = (worker) ->
  return unless worker?

  workers = workers.filter (w) -> w isnt worker
  idleWorkers = idleWorkers.filter (w) -> w isnt worker

  for [jobId, jobState] from activeJobs
    continue unless jobState.worker is worker
    clearTimeout(jobState.timeoutRef)
    activeJobs.delete(jobId)
    jobState.reject new AppError('Worker terminated while processing job', 503)

terminateWorker = (worker, reason = 'unknown', shouldRespawn = true) ->
  return Promise.resolve() unless worker?
  return Promise.resolve() unless isWorkerManaged(worker)
  worker.__respawn = false unless shouldRespawn
  return worker.__terminationPromise if worker.__terminating

  worker.__terminating = true
  worker.__respawn = shouldRespawn

  idleWorkers = idleWorkers.filter (w) -> w isnt worker

  for [jobId, jobState] from activeJobs
    continue unless jobState.worker is worker
    clearTimeout(jobState.timeoutRef)
    activeJobs.delete(jobId)
    jobState.reject new AppError("Worker terminated (#{reason})", 503)

  worker.__terminationPromise = Promise.resolve(worker.terminate())
    .catch (err) ->
      logger.warn "Worker terminate warning: #{err.message}"

createWorker = ->
  worker = new Worker(workerScript, { resourceLimits: { maxOldGenerationSizeMb: 128, stackSizeMb: 4 } })
  worker.__terminating = false
  worker.__respawn = true

  worker.on 'message', (message) ->
    handleWorkerMessage(worker, message)

  worker.on 'error', (err) ->
    logger.error "Worker thread error: #{err.message}", { stack: err.stack }
    terminateWorker(worker, 'error', true)

  worker.on 'exit', (code) ->
    shouldRespawn = worker.__respawn isnt false

    if code isnt 0 and not isShuttingDown
      logger.warn "Worker exited with code #{code}"

    removeWorker(worker)

    if constants.WORKERS.ENABLED and isStarted and not isShuttingDown and shouldRespawn and workers.length < constants.WORKERS.MAX_WORKERS
      createWorker()

    dispatchQueue()

  workers.push(worker)
  setWorkerIdle(worker)

handleWorkerMessage = (worker, message) ->
  { id, ok, result, error } = message or {}
  return unless id?

  jobState = activeJobs.get(id)
  return unless jobState? and jobState.worker is worker

  clearTimeout(jobState.timeoutRef)
  activeJobs.delete(id)

  nowTs = Date.now()
  queueWaitMs = Math.max(0, (jobState.startedAt or nowTs) - (jobState.enqueuedAt or nowTs))
  execMs = Math.max(0, nowTs - (jobState.startedAt or nowTs))
  totalMs = Math.max(0, nowTs - (jobState.enqueuedAt or nowTs))

  if shouldLogPerf(totalMs, constants.PERF.SLOW_JOB_MS)
    logger.info 'worker_job_perf',
      jobId: id
      queueWaitMs: queueWaitMs
      execMs: execMs
      totalMs: totalMs
      queueDepth: queue.length

  setWorkerIdle(worker)

  if ok
    jobState.resolve(result)
  else
    err = new AppError(error?.message or 'Worker job failed', error?.status or 500, error?.details or null)
    err.name = error?.name if error?.name
    err.code = error?.code if error?.code
    jobState.reject(err)

  dispatchQueue()

dispatchOne = (worker, queued) ->
  { jobId, payload, resolve, reject, enqueuedAt } = queued
  clearTimeout(queued.queueTimer)
  startedAt = Date.now()

  timeoutRef = setTimeout((->
    if activeJobs.has(jobId)
      activeJobs.delete(jobId)
      reject new AppError('Worker job timeout', 503)
      terminateWorker(worker, 'timeout', true)
  ), constants.WORKERS.JOB_TIMEOUT_MS)

  activeJobs.set jobId,
    worker: worker
    resolve: resolve
    reject: reject
    timeoutRef: timeoutRef
    enqueuedAt: enqueuedAt
    startedAt: startedAt

  try
    worker.postMessage Object.assign({}, payload, { id: jobId })
  catch err
    clearTimeout(timeoutRef)
    activeJobs.delete(jobId)
    reject new AppError("Worker postMessage failed: #{err.message}", 503)
    terminateWorker(worker, 'postMessage_error', true)

dispatchQueue = ->
  return unless isStarted and not isShuttingDown
  while queue.length > 0 and idleWorkers.length > 0
    worker = idleWorkers.shift()
    continue unless isWorkerManaged(worker) and not worker.__terminating
    dispatchOne(worker, queue.shift())

start = ->
  return unless constants.WORKERS.ENABLED
  return if isStarted

  unless require('fs').existsSync(workerScript)
    throw new AppError('Worker build is missing', 503)
  isStarted = true
  isShuttingDown = false

  for i in [0...constants.WORKERS.MAX_WORKERS]
    createWorker()

  logger.info "Worker pool started", {
    maxWorkers: constants.WORKERS.MAX_WORKERS
    queueLimit: constants.WORKERS.QUEUE_LIMIT
    timeoutMs: constants.WORKERS.JOB_TIMEOUT_MS
  }

enqueue = (payload) ->
  if constants.WORKERS.ENABLED and not isStarted and not isShuttingDown
    start()

  ensureStarted()

  size = Buffer.byteLength(payload.markdown, 'utf8')
  queuedBytes = queue.reduce(((sum, job) -> sum + job.size), 0)
  if queue.length >= constants.WORKERS.QUEUE_LIMIT or queuedBytes + size > constants.WORKERS.QUEUE_BYTES
    throw new AppError('Worker queue is full, try again later', 503)

  new Promise (resolve, reject) ->
    jobId = nextJobId()
    queued = { jobId, payload, resolve, reject, size, enqueuedAt: Date.now() }
    queued.queueTimer = setTimeout((->
      index = queue.indexOf(queued)
      if index >= 0
        queue.splice(index, 1)
        reject new AppError('Worker queue timeout', 503)
    ), constants.WORKERS.QUEUE_TIMEOUT_MS)
    queue.push(queued)
    dispatchQueue()

runClean = (markdown, options = {}) ->
  enqueue
    type: 'clean'
    markdown: markdown
    options: options

runPreview = (markdown) ->
  enqueue
    type: 'preview'
    markdown: markdown

stop = ->
  return unless isStarted
  return stopPromise if stopPromise?

  stopPromise = do ->
    isShuttingDown = true

    while queue.length > 0
      queued = queue.shift()
      clearTimeout(queued.queueTimer)
      queued.reject new AppError('Worker pool is shutting down', 503)

    for [jobId, jobState] from activeJobs
      clearTimeout(jobState.timeoutRef)
      jobState.reject new AppError('Worker pool is shutting down', 503)

    activeJobs.clear()

    workersSnapshot = workers.slice()
    for worker in workersSnapshot
      await terminateWorker(worker, 'shutdown', false)

    workers = []
    idleWorkers = []
    queue = []
    isStarted = false
    isShuttingDown = false
    stopPromise = null

    logger.info 'Worker pool stopped'

  await stopPromise

module.exports = { start, stop, runClean, runPreview }
