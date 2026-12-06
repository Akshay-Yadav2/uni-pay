// Installable app (PWA): registers the service worker and runs the "Install app" button.
//
// Chrome, Edge and Android hand us a beforeinstallprompt event, so the button opens the
// browser's own install dialog straight away. Safari has no such event, so on iPhone/iPad
// and on Safari for Mac the button shows the two-tap steps instead. The button stays
// hidden when the app is already installed or the browser can't install apps.
(() => {
  if ("serviceWorker" in navigator) {
    window.addEventListener("load", () => {
      navigator.serviceWorker.register("/service-worker", { scope: "/" }).catch(() => {})
    })
  }

  const installed = window.matchMedia("(display-mode: standalone)").matches || navigator.standalone === true
  if (installed) return

  const ua = navigator.userAgent
  const ios = /iphone|ipad|ipod/i.test(ua) || (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1)
  const macSafari = !ios && /^((?!chrome|chromium|crios|fxios|edg|android).)*safari/i.test(ua)
  const manualSteps = ios ? "ios" : (macSafari ? "safari" : null)

  let installPrompt = null
  const all = (selector) => document.querySelectorAll(selector)
  const showButtons = (visible) => all("[data-pwa-install]").forEach((button) => { button.hidden = !visible })
  const closeHelp = () => all("[data-pwa-install-help]").forEach((help) => { help.hidden = true })

  window.addEventListener("beforeinstallprompt", (event) => {
    event.preventDefault()
    installPrompt = event
    showButtons(true)
  })

  window.addEventListener("appinstalled", () => {
    installPrompt = null
    showButtons(false)
    closeHelp()
  })

  const openHelp = (button) => {
    const help = button.closest("[data-pwa-install-root]").querySelector("[data-pwa-install-help]")
    help.querySelectorAll("[data-pwa-help]").forEach((step) => { step.hidden = step.dataset.pwaHelp !== manualSteps })
    help.hidden = !help.hidden
  }

  const install = async (button) => {
    if (installPrompt) {
      const prompt = installPrompt
      installPrompt = null // a prompt can only be shown once
      prompt.prompt()
      await prompt.userChoice
      // Installed or dismissed, this prompt is spent. If the student dismissed it, the
      // browser fires beforeinstallprompt again when it may ask again, and the button returns.
      showButtons(false)
    } else if (manualSteps) {
      openHelp(button)
    }
  }

  const start = () => {
    if (manualSteps) showButtons(true)
    all("[data-pwa-install]").forEach((button) => button.addEventListener("click", () => install(button)))
    all("[data-pwa-install-close]").forEach((close) => close.addEventListener("click", closeHelp))
    document.addEventListener("keydown", (event) => { if (event.key === "Escape") closeHelp() })
  }

  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start)
  else start()
})()
