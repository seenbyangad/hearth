import { Controller } from "@hotwired/stimulus"

// The big microphone button (version 6, "Talk out loud").
// Hold it and talk, let go to send. (Tapping it once also works: tap to start, tap again to send.)
// The recording goes to TranscriptionsController, which sends back the words.
// Then we tell the chat controller "the child said this" (the "heard" event), and it sends it like a typed message.
export default class extends Controller {
  static targets = ["label"]
  static values = { url: String }

  connect() {
    this.recording = false
    this.busy = false
  }

  // Leaving the page while listening: turn the microphone off (and don't send anything)
  disconnect() {
    if (this.recorder && this.recorder.state !== "inactive") {
      this.cancelled = true // send() sees this and sends nothing
      this.recorder.stop()
    }
    if (this.stream) this.stream.getTracks().forEach((track) => track.stop())
    this.recording = false
  }

  // Finger or mouse down: start listening
  async start(event) {
    event.preventDefault()
    if (this.busy) return
    if (this.recording) return this.stop() // second tap: send

    try {
      this.stream = await navigator.mediaDevices.getUserMedia({ audio: true })
    } catch {
      this.show("idle", "🎤 I need the microphone! Ask a grown-up to allow it.")
      return
    }

    this.chunks = []
    this.recorder = new MediaRecorder(this.stream)
    this.recorder.addEventListener("dataavailable", (e) => this.chunks.push(e.data))
    this.recorder.addEventListener("stop", () => this.send())
    this.recorder.start()
    this.recording = true
    this.startedAt = Date.now()
    this.show("listening", "Listening... let go to send")
  }

  // Finger or mouse up: stop and send (a very short press means "tap", so we keep listening)
  stop() {
    if (!this.recording) return
    if (Date.now() - this.startedAt < 400) {
      this.show("listening", "Listening... tap again to send")
      return
    }

    this.recording = false
    this.recorder.stop()
    this.stream.getTracks().forEach((track) => track.stop()) // the browser's "recording" light goes off
  }

  async send() {
    if (this.cancelled) return

    this.busy = true
    this.show("thinking", "Thinking...")

    const blob = new Blob(this.chunks, { type: this.recorder.mimeType })
    const form = new FormData()
    form.append("audio", blob, "recording")

    try {
      const response = await fetch(this.urlValue, {
        method: "POST",
        body: form,
        headers: { "X-CSRF-Token": document.querySelector("meta[name='csrf-token']").content }
      })
      const data = await response.json()

      if (data.text) {
        this.dispatch("heard", { detail: { text: data.text } })
        this.show("idle", "Hold to talk")
      } else {
        this.show("idle", data.error || "I didn't catch that. Try again!")
      }
    } catch {
      this.show("idle", "I didn't catch that. Try again!")
    }
    this.busy = false
  }

  // A long press on a phone opens a menu: not on our button
  ignore(event) {
    event.preventDefault()
  }

  // Changes the button's colour (with a CSS class) and its words
  show(state, text) {
    this.element.classList.remove("is-listening", "is-thinking")
    if (state === "listening") this.element.classList.add("is-listening")
    if (state === "thinking") this.element.classList.add("is-thinking")
    this.labelTarget.textContent = text
  }
}
