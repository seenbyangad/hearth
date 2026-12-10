import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="chat" (the chat page)
export default class extends Controller {
  static targets = ["messages", "form", "input", "submit", "quickReplies", "spoken"]

  // When the chat page opens, jump to the newest message at the bottom.
  // Then keep watching the messages: whenever one is added or grows (the mentor typing), scroll down again,
  // but only if the user is already at the bottom (so they can scroll up and read while the mentor types).
  connect() {
    this.followNewMessages = true
    this.scrollToBottom()

    this.observer = new MutationObserver(() => {
      if (this.followNewMessages) this.scrollToBottom()
    })
    this.observer.observe(this.messagesTarget, { childList: true, subtree: true, characterData: true })

    this.onScroll = () => { this.followNewMessages = this.isNearBottom() }
    this.messagesTarget.addEventListener("scroll", this.onScroll)
  }

  // Stop watching when we leave the chat page
  disconnect() {
    this.observer.disconnect()
    this.messagesTarget.removeEventListener("scroll", this.onScroll)
  }

  scrollToBottom() {
    this.messagesTarget.scrollTop = this.messagesTarget.scrollHeight
  }

  // True when the user is at the bottom of the chat, or very close to it (less than 80 pixels away)
  isNearBottom() {
    const distance = this.messagesTarget.scrollHeight - this.messagesTarget.scrollTop - this.messagesTarget.clientHeight
    return distance < 80
  }

  // Enter sends the message. Shift + Enter makes a new line instead.
  submitOnEnter(event) {
    if (event.key !== "Enter" || event.shiftKey || event.isComposing) return

    event.preventDefault() // stop Enter from adding a new line
    if (event.target.value.trim() === "") return // don't send empty messages
    if (this.submitTarget.disabled) return // the last message is still sending (Turbo turns the button off until it's done)

    this.formTarget.requestSubmit(this.submitTarget) // same as clicking the Send button
  }

  // A quick reply button was tapped: send its text, like typing it and pressing Enter
  sendQuickReply(event) {
    if (this.submitTarget.disabled) return // the last message is still sending

    this.inputTarget.value = event.params.text
    this.formTarget.requestSubmit(this.submitTarget)
  }

  // The 🎤 button heard the child (see recorder_controller.js): send it like a typed message
  sendHeard(event) {
    if (this.submitTarget.disabled) return // the last message is still sending

    this.inputTarget.value = event.detail.text
    this.spokenTarget.value = "1" // the child talked, so the friend will talk back
    this.formTarget.requestSubmit(this.submitTarget)
  }

  // Runs the moment the message is sent: empty the box straight away
  // (Turbo has already copied the text to send it, so this doesn't lose the message)
  // and follow the conversation again, so the user sees the mentor's reply.
  clearInput() {
    this.inputTarget.value = ""
    this.spokenTarget.value = "" // the next message is typed, unless the 🎤 says otherwise
    if (this.hasQuickRepliesTarget) this.quickRepliesTarget.replaceChildren() // the old buttons go away
    this.followNewMessages = true
    this.scrollToBottom()
  }
}
