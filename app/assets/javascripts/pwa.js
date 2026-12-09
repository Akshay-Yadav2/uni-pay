// Installable app (PWA): registers the service worker and runs the "Install app" button.
//
// The button shows in every browser unless Uni Pay is already installed. When the browser
// hands us a beforeinstallprompt event (Chrome, Edge, Android) the button opens the browser's
// own install dialog. Otherwise (Safari, Firefox, or Chrome on a site it won't offer to
// install) it shows the steps for that browser's menu.
(() => {
  if ("serviceWorker" in navigator) {
    window.addEventListener("load", () => {
      navigator.serviceWorker.register("/service-worker", { scope: "/" }).catch(() => {})
    })
  }

  const installed = window.matchMedia("(display-mode: standalone)").matches || navigator.standalone === true
  if (installed) return

  const ua = navigator.userAgent
  const android = /android/i.test(ua)
  // iPads say they are Macs, so a "Mac" with a touch screen is an iPad.
  const ios = !android && (/iphone|ipad|ipod/i.test(ua) || (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1))
  const browserSteps = () => {
    if (ios) return "ios"
    if (android) return "android"
    if (/firefox|fxios/i.test(ua)) return "firefox"
    if (/chrome|chromium|crios|edg/i.test(ua)) return "chrome"
    if (/safari/i.test(ua)) return "safari"
    return "other"
  }
  const manualSteps = browserSteps()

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
      // Installed or dismissed, this prompt is spent. After that the button shows the menu
      // steps, and the browser fires beforeinstallprompt again when it may ask again.
    } else {
      openHelp(button)
    }
  }

  const start = () => {
    showButtons(true)
    all("[data-pwa-install]").forEach((button) => button.addEventListener("click", () => install(button)))
    all("[data-pwa-install-close]").forEach((close) => close.addEventListener("click", closeHelp))
    document.addEventListener("keydown", (event) => { if (event.key === "Escape") closeHelp() })
  }

  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start)
  else start()
})()
