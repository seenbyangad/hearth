import { Controller } from "@hotwired/stimulus"

// The "🔊 Listen" button next to a friend's answer (version 6, "Talk out loud").
// Plays the answer in the friend's voice. When the child talked with the 🎤, the answer plays by itself (autoplay).
//
// The whole page shares ONE audio player, so only one answer plays at a time.
// Phones (Safari on iPhone) only let a page play sound that starts with a tap. So when the child taps 🎤,
// the recorder asks us to "unlock" the player (it plays a tiny silence during the tap), and a few seconds later
// the same player is allowed to play the friend's answer by itself.
const player = new Audio()
const SILENCE = "data:audio/wav;base64,UklGRiQAAABXQVZFZm10IBAAAAABAAEARKwAAIhYAQACABAAZGF0YQAAAAA="
let playingButton = null // the 🔊 button of the answer that's playing

window.addEventListener("hearth:unlock-audio", () => {
  if (playingButton) return // something is already playing: it's unlocked
  player.src = SILENCE
  player.play().catch(() => {}) // if it doesn't work, the 🔊 Listen button still does
})

const stopped = () => {
  if (playingButton) playingButton.classList.remove("is-playing")
  playingButton = null
}
player.addEventListener("ended", stopped)
// (switching to another answer also sends a late "pause": by then the player is playing again, so we ignore it)
player.addEventListener("pause", () => { if (player.paused) stopped() })

export default class extends Controller {
  static values = { src: String, autoplay: Boolean }

  connect() {
    if (this.autoplayValue) this.play()
  }

  play() {
    stopped() // the answer that was playing stops being "the one playing"
    playingButton = this.element
    this.element.classList.add("is-playing")

    player.src = this.srcValue
    // The browser may refuse to play (no tap yet): then the 🔊 Listen button is still there
    player.play().catch(stopped)
  }
}
