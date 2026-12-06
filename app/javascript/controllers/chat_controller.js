import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="chat" (the chat page)
export default class extends Controller {
  static targets = ["messages", "form"]

  // When the chat page opens, jump to the newest message at the bottom
  connect() {
    this.messagesTarget.scrollTop = this.messagesTarget.scrollHeight
  }

  // Enter sends the message. Shift + Enter makes a new line instead.
  submitOnEnter(event) {
    if (event.key !== "Enter" || event.shiftKey || event.isComposing) return

    event.preventDefault() // stop Enter from adding a new line
    if (event.target.value.trim() === "") return // don't send empty messages

    this.formTarget.requestSubmit() // same as clicking the Send button
  }
}
