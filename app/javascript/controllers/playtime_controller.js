import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// In kid mode, every minute the page is on screen, we tell Hearth "still playing" (see PlaytimesController).
// Turbo makes a new page (and a new copy of this controller) every time the child taps a link, so we remember
// when we last said "still playing" in sessionStorage: that way changing pages often still counts.
// Hearth answers with the minutes left today (shown in the sidebar), and goodnight: true when they're used up.
export default class extends Controller {
  static targets = ["minutesLeft"]
  static values = { url: String, goodnightUrl: String }

  connect() {
    // Check every 10 seconds if a minute has passed since the last "still playing"
    this.timer = setInterval(() => this.beatIfAMinutePassed(), 10 * 1000)
  }

  disconnect() {
    clearInterval(this.timer)
  }

  beatIfAMinutePassed() {
    const lastBeat = Number(sessionStorage.getItem("hearthLastBeat") || 0)
    if (Date.now() - lastBeat < 60 * 1000) return

    sessionStorage.setItem("hearthLastBeat", Date.now())
    if (lastBeat === 0) return // the very first time: start counting from now
    this.beat()
  }

  async beat() {
    if (document.visibilityState !== "visible") return // only count time when the page is on screen

    try {
      const response = await fetch(this.urlValue, {
        method: "POST",
        headers: { "X-CSRF-Token": document.querySelector("meta[name='csrf-token']").content }
      })
      const data = await response.json()

      this.minutesLeftTarget.textContent = data.minutes_left
      if (data.goodnight) Turbo.visit(this.goodnightUrlValue)
    } catch {
      // No internet for a moment: we'll try again next minute
    }
  }
}
