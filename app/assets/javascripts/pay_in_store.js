// Pay in store: while the student's code is waiting, reload the code area every 3 seconds,
// so "Paid ... to Tandon Cafe" (or "expired") shows up without the student reloading.
(() => {
  const REFRESH_EVERY_MS = 3000

  const waiting = () => document.querySelector("#pay-in-store-slot[data-pay-in-store-waiting]")
  if (!waiting()) return

  const refresh = async () => {
    try {
      const response = await fetch(window.location.pathname, { credentials: "same-origin", headers: { Accept: "text/html" } })
      if (!response.ok || response.redirected) return
      const freshPage = new DOMParser().parseFromString(await response.text(), "text/html")
      const fresh = freshPage.getElementById("pay-in-store-slot")
      const slot = waiting()
      if (!fresh || !slot) return

      // Same code still waiting: leave the page alone.
      if (fresh.hasAttribute("data-pay-in-store-waiting")) return

      slot.replaceWith(document.importNode(fresh, true))

      // The header balance drops once the shop takes the payment.
      const balance = document.querySelector(".nav-balance")
      const freshBalance = freshPage.querySelector(".nav-balance")
      if (balance && freshBalance) balance.textContent = freshBalance.textContent
      clearInterval(timer)
    } catch {
      // Offline for a moment: the next refresh will catch up.
    }
  }

  const timer = setInterval(refresh, REFRESH_EVERY_MS)
})()
