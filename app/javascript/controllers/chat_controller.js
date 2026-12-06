import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="chat" (the chat page)
export default class extends Controller {
  static targets = ["messages", "form", "input", "submit"]

  // When the chat page opens, jump to the newest message at the bottom.
  // Then keep watching the messages: whenever one is added or grows (the mentor typing), scroll down again.
  connect() {
    this.scrollToBottom()

    this.observer = new MutationObserver(() => this.scrollToBottom())
    this.observer.observe(this.messagesTarget, { childList: true, subtree: true, characterData: true })
  }

  // Stop watching when we leave the chat page
  disconnect() {
    this.observer.disconnect()
  }

  scrollToBottom() {
    this.messagesTarget.scrollTop = this.messagesTarget.scrollHeight
  }

  // Enter sends the message. Shift + Enter makes a new line instead.
  submitOnEnter(event) {
    if (event.key !== "Enter" || event.shiftKey || event.isComposing) return

    event.preventDefault() // stop Enter from adding a new line
    if (event.target.value.trim() === "") return // don't send empty messages

    this.formTarget.requestSubmit(this.submitTarget) // same as clicking the Send button
  }

  // Runs the moment the message is sent: empty the box straight away
  // (Turbo has already copied the text to send it, so this doesn't lose the message)
  clearInput() {
    this.inputTarget.value = ""
  }
}
