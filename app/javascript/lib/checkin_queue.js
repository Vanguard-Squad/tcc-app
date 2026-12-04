import { Turbo } from "@hotwired/turbo-rails"

const STORAGE_KEY_PREFIX = "navway:pending-checkins:"
const LEGACY_STORAGE_KEY = "navway:pending-checkins"
const LEGACY_NOTICE_KEY = "navway:legacy-checkins-notice"
const QR_CHECKIN_PATH = "/aluno/checkin/qr"
const RETRY_INTERVAL_MS = 15_000
const MAX_RETRY_INTERVAL_MS = 5 * 60_000
const MAX_QUEUE_AGE_MS = 7 * 24 * 60 * 60_000

let flushing = false
let authenticationBlocked = false
let retryAt = 0
let failures = 0
let pendingQueueNotices = []
let pendingQueueAlert = false

function currentUserId() {
  return document.querySelector("meta[name='navway-user-id']")?.content || null
}

function storageKey(userId) {
  return `${STORAGE_KEY_PREFIX}${encodeURIComponent(userId)}`
}

function withQueueLock(userId, operation) {
  if (navigator.locks?.request) {
    return navigator.locks.request(`navway-checkins:${userId}`, operation).catch(() => operation())
  }

  return operation()
}

function announce(message, type = "alert") {
  const parent = document.querySelector(".app-content") || document.body
  let stack = parent.querySelector("[data-checkin-sync-notices]")

  if (!stack) {
    stack = document.createElement("div")
    stack.className = "flash-stack"
    stack.dataset.checkinSyncNotices = ""
    stack.setAttribute("role", "status")
    parent.prepend(stack)
  }

  const notice = document.createElement("p")
  notice.className = `flash flash-${type}`
  notice.textContent = message
  stack.replaceChildren(notice)
}

function saveQueue(userId, items) {
  try {
    const key = storageKey(userId)
    if (items.length) localStorage.setItem(key, JSON.stringify(items))
    else localStorage.removeItem(key)
    return true
  } catch {
    return false
  }
}

function isQrCheckin(item) {
  try {
    return new URL(item.url, window.location.origin).pathname === QR_CHECKIN_PATH
  } catch {
    return false
  }
}

function readQueue(userId) {
  try {
    const parsed = JSON.parse(localStorage.getItem(storageKey(userId)) || "[]")
    if (!Array.isArray(parsed)) throw new TypeError("Invalid check-in queue")

    const current = parsed.filter(item => item && item.user_id === userId && typeof item.id === "string")
    const qrCheckins = current.filter(isQrCheckin)
    const manualCheckins = current.filter(item => !isQrCheckin(item))
    const now = Date.now()
    const valid = manualCheckins.filter(item => Number.isFinite(item.created_at) && now - item.created_at <= MAX_QUEUE_AGE_MS)
    const expired = manualCheckins.length - valid.length

    if (qrCheckins.length || expired) {
      saveQueue(userId, valid)
      const notices = []
      if (qrCheckins.length) {
        notices.push(qrCheckins.length === 1
          ? "Um check-in por QR pendente foi descartado e não será enviado. Leia o código novamente com conexão ativa."
          : `${qrCheckins.length} check-ins por QR pendentes foram descartados e não serão enviados. Leia o código novamente com conexão ativa.`)
      }
      if (expired) {
        notices.push(`${expired === 1 ? "Um check-in offline expirou" : `${expired} check-ins offline expiraram`} e não foram sincronizados. Confira o registro na sua viagem.`)
      }
      pendingQueueNotices.push(...notices)
      pendingQueueAlert = true
    }

    return valid
  } catch {
    saveQueue(userId, [])
    announce("A fila local de check-ins estava inválida e foi limpa. Confira seu registro na viagem.", "alert")
    return []
  }
}

function csrfToken() {
  return document.querySelector("meta[name='csrf-token']")?.content
}

async function removeQueuedItem(userId, id) {
  await withQueueLock(userId, () => {
    const items = readQueue(userId)
    saveQueue(userId, items.filter(item => item.id !== id))
  })
}

function retryLater() {
  failures++
  retryAt = Date.now() + Math.min(RETRY_INTERVAL_MS * (2 ** (failures - 1)), MAX_RETRY_INTERVAL_MS)
}

async function send(item) {
  try {
    const url = new URL(item.url, window.location.href)
    if (url.origin !== window.location.origin || !Array.isArray(item.fields)) {
      return { kind: "rejected", message: "O check-in salvo neste aparelho estava inválido e não foi enviado." }
    }

    const body = new FormData()
    for (const [ key, value ] of item.fields) {
      if (key !== "authenticity_token") body.append(key, value)
    }

    const response = await fetch(url.href, {
      method: "POST",
      body,
      credentials: "same-origin",
      headers: {
        "X-CSRF-Token": csrfToken(),
        "X-Navway-Checkin-Sync": "true",
        "Accept": "application/json"
      }
    })
    const payload = response.headers.get("content-type")?.includes("application/json")
      ? await response.json()
      : null

    if (response.status === 401 || response.status === 403 || response.redirected) {
      return { kind: "authentication", status: response.status, message: payload?.message }
    }

    if (response.status === 422 && !payload) {
      return { kind: "authentication", status: response.status, message: "Sua sessão precisa ser renovada antes de sincronizar o check-in." }
    }

    if (response.status >= 500 || response.status === 429 || !payload) {
      return { kind: "temporary", message: payload?.message }
    }

    if (payload.event_id !== item.id) return { kind: "temporary" }

    if ([ "confirmed", "already_confirmed" ].includes(payload.result) && payload.event_id === item.id) {
      return { kind: "confirmed" }
    }

    if (payload.result === "rejected" || (response.status >= 400 && response.status < 500)) {
      return { kind: "rejected", message: payload.message || "O servidor recusou o check-in. Confira sua viagem." }
    }

    return { kind: "temporary", message: payload.message }
  } catch {
    return { kind: "temporary" }
  }
}

function makeItem({ url, fields }) {
  const userId = currentUserId()
  if (!userId) return null

  return {
    id: fields.find(([ key ]) => key === "event_id")?.[1],
    user_id: userId,
    created_at: Date.now(),
    url,
    fields
  }
}

function navigateToTrip() {
  Turbo.visit("/aluno", { action: "replace" })
}

export async function enqueue(item) {
  if (!item?.user_id || !item.id || item.user_id !== currentUserId()) return false

  return withQueueLock(item.user_id, () => {
    const items = readQueue(item.user_id)
    if (items.some(existing => existing.id === item.id)) return true

    return saveQueue(item.user_id, [ ...items, item ])
  })
}

export function pendingCount() {
  const userId = currentUserId()
  return userId ? readQueue(userId).length : 0
}

export async function submitCheckin({ url, fields, onlineOnly = false }) {
  const item = makeItem({ url, fields })
  if (!item) {
    announce("Não foi possível identificar sua conta. Entre novamente antes de registrar o check-in.", "alert")
    return
  }

  if (!navigator.onLine) {
    if (onlineOnly) {
      announce("Check-in por QR só pode ser registrado com conexão ativa. Leia o código novamente quando estiver online.", "alert")
      return
    }

    if (await enqueue(item)) announce("Check-in salvo neste aparelho. Será sincronizado quando a conexão voltar.", "notice")
    else announce("O armazenamento deste aparelho não permitiu salvar o check-in offline. Mantenha esta tela aberta até a conexão voltar.", "alert")
    return
  }

  const result = await send(item)
  if (result.kind === "confirmed") {
    failures = 0
    retryAt = 0
    navigateToTrip()
  } else if (result.kind === "rejected") {
    announce(result.message, "alert")
  } else if (onlineOnly) {
    announce(result.message || "Não foi possível confirmar o check-in por QR. Conecte-se à internet e tente novamente.", "alert")
    if (result.kind === "authentication" && (result.status === 401 || result.message?.includes("sessão"))) Turbo.visit("/login")
  } else {
    if (!await enqueue(item)) {
      announce("Não foi possível confirmar nem salvar o check-in neste aparelho. Confira sua conexão e tente novamente.", "alert")
    } else if (result.kind === "authentication") {
      authenticationBlocked = true
      announce(result.message || "Sua sessão precisa ser renovada antes de sincronizar o check-in.", "alert")
      if (result.status === 401 || result.message?.includes("sessão")) Turbo.visit("/login")
    } else {
      retryLater()
      announce("Não foi possível confirmar o check-in. Ele foi salvo e será tentado novamente.", "alert")
    }
  }
}

export async function flush() {
  const userId = currentUserId()
  if (flushing || authenticationBlocked || !navigator.onLine || !userId || Date.now() < retryAt) return

  const items = readQueue(userId)
  if (!items.length) return

  flushing = true
  let confirmed = 0
  let rejected = false
  let paused = false

  try {
    for (const item of items) {
      if (!navigator.onLine || currentUserId() !== userId) break

      const result = await send(item)
      if (result.kind === "confirmed") {
        await removeQueuedItem(userId, item.id)
        confirmed++
        failures = 0
        retryAt = 0
      } else if (result.kind === "rejected") {
        await removeQueuedItem(userId, item.id)
        announce(result.message, "alert")
        rejected = true
      } else if (result.kind === "authentication") {
        authenticationBlocked = true
        paused = true
        announce(result.message || "Entre novamente para sincronizar os check-ins pendentes.", "alert")
        break
      } else {
        retryLater()
        break
      }
    }
  } finally {
    flushing = false
  }

  if (confirmed && !rejected && !paused && window.location.pathname.startsWith("/aluno")) navigateToTrip()
}

function restoreNotice() {
  try {
    if (localStorage.getItem(LEGACY_STORAGE_KEY) && !sessionStorage.getItem(LEGACY_NOTICE_KEY)) {
      sessionStorage.setItem(LEGACY_NOTICE_KEY, "shown")
      announce("Há check-ins antigos sem vínculo com uma conta. Eles foram mantidos neste aparelho e não serão enviados automaticamente. Confira sua viagem e registre novamente se necessário.", "alert")
    }
  } catch {
    // A ausência de armazenamento de sessão não impede o uso online.
  }
}

function onTurboLoad() {
  authenticationBlocked = false
  restoreNotice()
  const count = pendingCount()
  if (count) pendingQueueNotices.push(`${count} ${count === 1 ? "check-in pendente" : "check-ins pendentes"} para sincronizar.`)
  if (pendingQueueNotices.length) announce(pendingQueueNotices.join(" "), pendingQueueAlert ? "alert" : "notice")
  pendingQueueNotices = []
  pendingQueueAlert = false
  flush()
}

window.addEventListener("online", flush)
document.addEventListener("turbo:load", onTurboLoad)
setInterval(flush, RETRY_INTERVAL_MS)
restoreNotice()
