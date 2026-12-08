import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// In kid mode, every minute the page is on screen, we tell Hearth "still playing" (see PlaytimesController).
// Hearth answers with:
// - goodnight: the daily time is used up, or it's bedtime → go to the Goodnight page
// - wiggle_break: 20 minutes in a row → show a wiggle break for 30 seconds
export default class extends Controller {
  static targets = ["overlay", "move", "countdown", "back"]
  static values = { url: String, goodnightUrl: String }

  // Silly moves for the wiggle break (one is picked each time)
  static moves = [
    "🦒 Stretch up tall like a giraffe!",
    "🐸 Hop like a frog, 5 times!",
    "🍮 Wiggle like a jelly!",
    "🎈 Take 3 big balloon breaths!",
    "⭐ Make a starfish shape: arms and legs wide!",
    "🐧 Waddle like a penguin around the room!"
  ]

  connect() {
    this.timer = setInterval(() => this.beat(), 60 * 1000)
  }

  disconnect() {
    clearInterval(this.timer)
    clearInterval(this.countdownTimer)
  }

  async beat() {
    if (document.visibilityState !== "visible") return // only count time when the page is on screen

    try {
      const response = await fetch(this.urlValue, {
        method: "POST",
        headers: { "X-CSRF-Token": document.querySelector("meta[name='csrf-token']").content }
      })
      const data = await response.json()

      if (data.goodnight) {
        Turbo.visit(this.goodnightUrlValue)
      } else if (data.wiggle_break) {
        this.showBreak()
      }
    } catch {
      // No internet for a moment: we'll try again next minute
    }
  }

  showBreak() {
    const moves = this.constructor.moves
    this.moveTarget.textContent = moves[Math.floor(Math.random() * moves.length)]
    this.backTarget.hidden = true
    this.overlayTarget.hidden = false

    let seconds = 30
    this.countdownTarget.textContent = seconds
    this.countdownTimer = setInterval(() => {
      seconds -= 1
      this.countdownTarget.textContent = seconds
      if (seconds <= 0) {
        clearInterval(this.countdownTimer)
        this.backTarget.hidden = false
      }
    }, 1000)
  }

  closeBreak() {
    this.overlayTarget.hidden = true
  }
}
