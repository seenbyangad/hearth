import { Controller } from "@hotwired/stimulus"

// The 🎤 button (version 6, "Talk out loud"): tap it and talk, tap it again when you're done.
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

  // One tap starts listening, the next tap sends
  toggle() {
    if (this.busy) return
    if (this.recording) {
      this.stop()
    } else {
      // This tap also lets the friend's answer play by itself later, on phones (see speaker_controller.js)
      window.dispatchEvent(new CustomEvent("hearth:unlock-audio"))
      this.start()
    }
  }

  async start() {
    try {
      this.stream = await navigator.mediaDevices.getUserMedia({ audio: true })
    } catch {
      this.show("idle", "Mic is off") // the browser said no: a grown-up can allow it
      return
    }

    this.chunks = []
    this.recorder = new MediaRecorder(this.stream)
    this.recorder.addEventListener("dataavailable", (e) => this.chunks.push(e.data))
    this.recorder.addEventListener("stop", () => this.send())
    this.recorder.start()
    this.recording = true
    this.show("listening", "Done")
  }

  stop() {
    this.recording = false
    this.recorder.stop()
    this.stream.getTracks().forEach((track) => track.stop()) // the browser's "recording" light goes off
  }

  async send() {
    if (this.cancelled) return

    this.busy = true
    this.show("thinking", "...")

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
        this.show("idle", "Talk")
      } else {
        this.show("idle", "Try again")
      }
    } catch {
      this.show("idle", "Try again")
    }
    this.busy = false
  }

  // Changes the button's colour (with a CSS class) and its words
  show(state, text) {
    this.element.classList.remove("is-listening", "is-thinking")
    if (state === "listening") this.element.classList.add("is-listening")
    if (state === "thinking") this.element.classList.add("is-thinking")
    this.labelTarget.textContent = text
  }
}
