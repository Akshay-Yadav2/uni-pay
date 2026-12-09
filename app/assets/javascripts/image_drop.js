// Drag-and-drop picture field: dropping a file on the box fills the hidden file input
// and shows a preview. Clicking the box still opens the normal file picker.
document.addEventListener("DOMContentLoaded", () => {
  document.querySelectorAll("[data-image-drop]").forEach((box) => {
    const input = box.querySelector("input[type=file]")
    const zone = box.querySelector(".drop-zone")
    const preview = box.querySelector("[data-drop-preview]")
    const label = box.querySelector("[data-drop-text]")

    const showChosenFile = () => {
      const file = input.files[0]
      if (!file) return

      label.textContent = file.name
      preview.src = URL.createObjectURL(file)
      preview.hidden = false
    }

    ;["dragenter", "dragover"].forEach((type) => {
      zone.addEventListener(type, (event) => {
        event.preventDefault()
        zone.classList.add("is-dragging")
      })
    })

    ;["dragleave", "drop"].forEach((type) => {
      zone.addEventListener(type, () => zone.classList.remove("is-dragging"))
    })

    zone.addEventListener("drop", (event) => {
      event.preventDefault()
      if (event.dataTransfer.files.length === 0) return

      input.files = event.dataTransfer.files
      showChosenFile()
    })

    input.addEventListener("change", showChosenFile)
  })
})
