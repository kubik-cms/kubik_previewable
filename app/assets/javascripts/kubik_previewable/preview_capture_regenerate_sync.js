// kubik-interface-tabbed toggles panes but not per-variant regenerate forms in preview captures.
function syncPreviewCaptureRegenerateForms(root) {
  if (!root) return

  const activeTab = root.querySelector(".kubik-interface-tabbed__tab.is-active")
  const activePanelId = activeTab?.dataset.panelId

  root.querySelectorAll(".kubik-preview-captures__regenerate-form").forEach((form) => {
    form.classList.toggle("is-active", form.dataset.panelId === activePanelId)
  })
}

function initPreviewCaptureRegenerateSync() {
  document.querySelectorAll(".kubik-preview-captures").forEach(syncPreviewCaptureRegenerateForms)
}

document.addEventListener("click", (event) => {
  const tab = event.target.closest(".kubik-preview-captures .kubik-interface-tabbed__tab")
  if (!tab) return

  const root = tab.closest(".kubik-preview-captures")
  requestAnimationFrame(() => syncPreviewCaptureRegenerateForms(root))
})

document.addEventListener("turbo:load", initPreviewCaptureRegenerateSync)
document.addEventListener("DOMContentLoaded", initPreviewCaptureRegenerateSync)
