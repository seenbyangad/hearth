import { Controller } from "@hotwired/stimulus"

// The 🔊 button next to a friend's answer (version 6, "Talk out loud").
// Plays the answer in the friend's voice. A new answer that arrives live plays by itself (autoplay).
// It also tells the page when a friend starts and stops talking (the call screen animates the friend's face).
//
// Only one answer plays at a time, so we keep the one that's playing in a variable shared by every button.
let playing = null

export default class extends Controller {
  static values = { src: String, autoplay: Boolean }

  connect() {
    if (this.autoplayValue) this.play()
  }

  play() {
    if (playing) playing.pause() // stop the answer that's already playing

    const audio = new Audio(this.srcValue)
    playing = audio

    audio.addEventListener("play", () => {
      this.element.classList.add("is-playing")
      window.dispatchEvent(new CustomEvent("friend:talking"))
    })
    const stopped = () => {
      this.element.classList.remove("is-playing")
      window.dispatchEvent(new CustomEvent("friend:quiet"))
    }
    audio.addEventListener("ended", stopped)
    audio.addEventListener("pause", stopped)

    // The browser may refuse to play before the child has touched the page: then the 🔊 button is still there
    audio.play().catch(() => stopped())
  }
}
