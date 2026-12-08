import { Controller } from "@hotwired/stimulus"

// The call screen (version 6): the friend's face ripples while they talk.
// speaker_controller.js tells the whole page when a friend starts ("friend:talking") and stops ("friend:quiet").
export default class extends Controller {
  static targets = ["friend"]

  connect() {
    this.talking = () => this.friendTarget.classList.add("is-talking")
    this.quiet = () => this.friendTarget.classList.remove("is-talking")
    window.addEventListener("friend:talking", this.talking)
    window.addEventListener("friend:quiet", this.quiet)
  }

  disconnect() {
    window.removeEventListener("friend:talking", this.talking)
    window.removeEventListener("friend:quiet", this.quiet)
  }
}
