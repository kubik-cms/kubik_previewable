import { Turbo } from "@hotwired/turbo-rails"

const PREVIEW_CAPTURE_INNER_ID_PREFIX = "kubik_preview_captures_inner_"

function previewCaptureRoots() {
  return document.querySelectorAll(".kubik-preview-captures")
}

function rememberActivePreviewVariant(root, variantKey) {
  if (!root || !variantKey) return
  root.dataset.activePreviewVariant = variantKey
}

function activatePreviewVariantTab(root, variantKey) {
  if (!root || !variantKey) return

  root.querySelectorAll(".kubik-interface-tabbed__tab").forEach((tab) => {
    const active = tab.dataset.panelId === variantKey
    tab.classList.toggle("is-active", active)
    tab.setAttribute("aria-selected", active ? "true" : "false")
  })

  root.querySelectorAll(".kubik-interface-tabbed__pane").forEach((pane) => {
    const active = pane.dataset.panelId === variantKey
    pane.classList.toggle("is-active", active)
  })

  syncPreviewCaptureRegenerateForms(root)
}

function restoreActivePreviewVariant(root) {
  if (!root) return
  const variant = root.dataset.activePreviewVariant
  if (!variant) return

  activatePreviewVariantTab(root, variant)
}

function restoreAllPreviewCaptureVariants() {
  previewCaptureRoots().forEach(restoreActivePreviewVariant)
}

function syncPreviewCaptureRegenerateForms(root) {
  if (!root) return

  const activeTab = root.querySelector(".kubik-interface-tabbed__tab.is-active")
  const activePanelId = activeTab?.dataset.panelId

  root.querySelectorAll(".kubik-preview-captures__regenerate-form").forEach((form) => {
    form.classList.toggle("is-active", form.dataset.panelId === activePanelId)
  })
}

function initPreviewCaptureRegenerateSync() {
  previewCaptureRoots().forEach(syncPreviewCaptureRegenerateForms)
}

function afterPreviewCaptureStreamUpdate() {
  queueMicrotask(() => {
    restoreAllPreviewCaptureVariants()
    initPreviewCaptureRegenerateSync()
  })
}

function streamElementTargetsPreviewCapture(streamElement) {
  if (!streamElement) return false
  const target = streamElement.getAttribute?.("target")
  if (target?.startsWith(PREVIEW_CAPTURE_INNER_ID_PREFIX)) return true
  const html = streamElement.innerHTML || streamElement.textContent || ""
  return html.includes(PREVIEW_CAPTURE_INNER_ID_PREFIX) && html.includes("kubik-preview-captures")
}

function observePreviewCapturePanels() {
  previewCaptureRoots().forEach((root) => {
    if (root.dataset.kubikPreviewCaptureObserved === "true") return
    root.dataset.kubikPreviewCaptureObserved = "true"

    const observer = new MutationObserver(() => afterPreviewCaptureStreamUpdate())
    observer.observe(root, { childList: true, subtree: true })
  })
}

document.addEventListener("turbo:before-stream-render", (event) => {
  if (streamElementTargetsPreviewCapture(event.detail?.newStreamElement)) {
    previewCaptureRoots().forEach((root) => {
      const tab = root.querySelector(".kubik-interface-tabbed__tab.is-active")
      if (tab?.dataset.panelId) root.dataset.activePreviewVariant = tab.dataset.panelId
    })
  }
})

document.addEventListener("turbo:after-stream-render", (event) => {
  if (streamElementTargetsPreviewCapture(event.detail?.newStreamElement)) {
    afterPreviewCaptureStreamUpdate()
  }
})

function isPreviewCaptureRegenerateForm(form) {
  return (
    form instanceof HTMLFormElement &&
    form.closest(".kubik-preview-captures") &&
    /regenerate_preview_capture/.test(form.action)
  )
}

document.addEventListener(
  "submit",
  (event) => {
    const form = event.target
    if (!isPreviewCaptureRegenerateForm(form)) return

    event.preventDefault()
    event.stopPropagation()

    const root = form.closest(".kubik-preview-captures")
    rememberActivePreviewVariant(root, form.dataset.panelId)

    void submitRegenerateTurboStream(form)
  },
  true,
)

async function submitRegenerateTurboStream(form) {
  const submit = form.querySelector('[type="submit"]')
  if (submit?.disabled) return

  const previousLabel = submit?.tagName === "INPUT" ? submit.value : submit?.textContent
  if (submit) {
    submit.disabled = true
    if (submit.tagName === "INPUT") submit.value = "Regenerating…"
    else submit.textContent = "Regenerating…"
  }

  const csrf =
    form.querySelector('input[name="authenticity_token"]')?.value ||
    document.querySelector('meta[name="csrf-token"]')?.getAttribute("content")

  try {
    const response = await fetch(form.action, {
      method: (form.method || "post").toUpperCase(),
      body: new FormData(form),
      headers: {
        Accept: "text/vnd.turbo-stream.html",
        "X-Requested-With": "XMLHttpRequest",
        ...(csrf ? { "X-CSRF-Token": csrf } : {}),
      },
      credentials: "same-origin",
    })

    if (!response.ok) return

    const html = await response.text()
    if (html.trim()) {
      Turbo.renderStreamMessage(html)
      afterPreviewCaptureStreamUpdate()
    }
  } finally {
    if (submit) {
      submit.disabled = false
      if (submit.tagName === "INPUT") submit.value = previousLabel
      else submit.textContent = previousLabel
    }
  }
}

document.addEventListener(
  "click",
  (event) => {
    const tab = event.target.closest(".kubik-preview-captures .kubik-interface-tabbed__tab")
    if (!tab) return

    event.preventDefault()
    event.stopImmediatePropagation()

    const root = tab.closest(".kubik-preview-captures")
    const panelId = tab.dataset.panelId
    rememberActivePreviewVariant(root, panelId)
    activatePreviewVariantTab(root, panelId)
  },
  true,
)

function initPreviewCapturePanel() {
  initPreviewCaptureRegenerateSync()
  observePreviewCapturePanels()
}

document.addEventListener("turbo:load", initPreviewCapturePanel)
document.addEventListener("DOMContentLoaded", initPreviewCapturePanel)