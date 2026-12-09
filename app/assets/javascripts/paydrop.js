// PayDrop: finds the friends standing next to you.
//
// While the PayDrop page is open this shares the phone's location with the server
// (PATCH /paydrop/location), which is how PaydropPresence knows who is nearby. It sends
// again every 15 seconds so the student stays "nearby" (the server forgets a location
// after 5 minutes), and every 5 seconds it reloads the nearby list and the incoming-code
// panel, so a friend appears, and a code shows up, without anyone reloading the page.
// Sharing stops while the page is hidden, to save battery, and starts again when it's back.
//
// A friend's code pops up over the page. When they type it in, the server starts sending a
// hidden "Payment received" pop-up; if it is for a code this page was showing, it is shown
// instead of the code, and a few seconds later the student is taken home.
(() => {
  const root = document.querySelector("[data-paydrop]")
  if (!root) return

  const SEND_EVERY_MS = 15000
  const REFRESH_EVERY_MS = 5000
  const GO_HOME_AFTER_MS = 4000
  const status = root.querySelector("[data-paydrop-status]")
  const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content

  let lastPosition = null
  let watchId = null
  let sendTimer = null
  let refreshTimer = null
  const canLocate = "geolocation" in navigator
  let received = false
  // PayDrops whose code this page has shown, so only those pop up "Payment received".
  const shownCodes = new Set()

  const rememberShownCode = () => {
    const popup = document.querySelector("#paydrop-incoming-slot [data-paydrop-request-id]")
    if (popup) shownCodes.add(popup.dataset.paydropRequestId)
  }

  const showReceived = (popup) => {
    received = true
    stop()
    document.getElementById("paydrop-incoming-slot").innerHTML = ""
    const slot = document.getElementById("paydrop-received-slot")
    slot.replaceChildren(popup)
    popup.hidden = false
    popup.querySelector("a")?.focus()
    setTimeout(() => { window.location.assign(root.dataset.homeUrl) }, GO_HOME_AFTER_MS)
  }

  const say = (text) => { if (status) status.textContent = text }

  const sendLocation = async () => {
    if (!lastPosition) return
    const { latitude, longitude } = lastPosition.coords
    try {
      const response = await fetch(root.dataset.locationUrl, {
        method: "PATCH",
        credentials: "same-origin",
        headers: { "X-CSRF-Token": csrfToken, "Content-Type": "application/x-www-form-urlencoded" },
        body: new URLSearchParams({ latitude, longitude })
      })
      if (response.ok) {
        say("Looking for Uni Pay users near you. Keep this page open.")
        refresh()
      } else {
        say("We couldn't share your location. Reload the page to try again.")
      }
    } catch {
      say("You're offline. PayDrop will keep trying.")
    }
  }

  // Swaps in the latest nearby list and incoming code, keeping the friend already picked.
  const refresh = async () => {
    try {
      const response = await fetch(root.dataset.refreshUrl, { credentials: "same-origin", headers: { Accept: "text/html" } })
      if (!response.ok || response.redirected) return
      const fresh = new DOMParser().parseFromString(await response.text(), "text/html")

      const list = document.getElementById("paydrop-nearby")
      const freshList = fresh.getElementById("paydrop-nearby")
      if (list && freshList && list.innerHTML !== freshList.innerHTML) {
        const picked = list.querySelector("input[type=radio]:checked")?.value
        list.innerHTML = freshList.innerHTML
        if (picked) {
          const again = list.querySelector(`input[type=radio][value="${CSS.escape(picked)}"]`)
          if (again) again.checked = true
        }
      }

      const freshReceived = fresh.querySelector("#paydrop-received-slot [data-paydrop-received-id]")
      if (!received && freshReceived && shownCodes.has(freshReceived.dataset.paydropReceivedId)) {
        showReceived(document.importNode(freshReceived, true))
        return
      }

      const incoming = document.getElementById("paydrop-incoming-slot")
      const freshIncoming = fresh.getElementById("paydrop-incoming-slot")
      if (incoming && freshIncoming && incoming.innerHTML !== freshIncoming.innerHTML) {
        incoming.innerHTML = freshIncoming.innerHTML
        rememberShownCode()
      }
    } catch {
      // Offline for a moment: the next refresh will catch up.
    }
  }

  const onPosition = (position) => {
    const first = lastPosition === null
    lastPosition = position
    if (first) sendLocation()
  }

  const onError = (error) => {
    if (error.code === error.PERMISSION_DENIED) {
      say("Location is blocked for Uni Pay. Allow location for this site in your browser settings, then reload, so friends nearby can find you.")
      stopSharing() // keep refreshing: a code, and the payment, can still arrive without location
    } else {
      say("We can't find your location right now. Still trying...")
    }
  }

  const start = () => {
    if (received) return
    if (refreshTimer === null) refreshTimer = setInterval(refresh, REFRESH_EVERY_MS)
    if (watchId !== null || !canLocate) return
    say("Finding your location...")
    watchId = navigator.geolocation.watchPosition(onPosition, onError, { enableHighAccuracy: true, maximumAge: 10000, timeout: 20000 })
    sendTimer = setInterval(sendLocation, SEND_EVERY_MS)
  }

  const stopSharing = () => {
    if (watchId !== null) navigator.geolocation.clearWatch(watchId)
    watchId = null
    clearInterval(sendTimer)
    sendTimer = null
  }

  const stop = () => {
    stopSharing()
    clearInterval(refreshTimer)
    refreshTimer = null
  }

  rememberShownCode()

  if (!canLocate) say("This browser can't share your location, so PayDrop can't find people nearby.")

  document.addEventListener("visibilitychange", () => {
    if (document.hidden) {
      stop()
    } else {
      lastPosition = null // send a fresh location straight away
      start()
    }
  })

  start()
})()
