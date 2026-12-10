import { Controller } from "@hotwired/stimulus"

// "Make a new friend": say your idea into the microphone, and ✨ writes the rest by itself
export default class extends Controller {
  static targets = ["input", "write"]

  heard(event) {
    this.inputTarget.value = event.detail.text
    this.writeTarget.click() // same as pressing ✨
  }
}
