import { Controller } from "@hotwired/stimulus"

// ⚡ Live call (the bonus in part 4 of the spec): talk at the same time, like a phone call.
// 1. Rails gives us a key that works for one minute (LiveCallsController#create).
// 2. The browser connects to OpenAI's realtime model with WebRTC: our microphone goes there, the friend's voice comes back.
// 3. Every line of the call is sent to Rails as soon as it's written down (#line). If the safety net says stop, we hang up.
// Calls last at most 5 minutes.
export default class extends Controller {
  static targets = ["button", "status"]
  static values = { keyUrl: String, lineUrl: String }

  disconnect() {
    this.hangUp()
  }

  toggle() {
    if (this.peer) {
      this.hangUp("Call ended. Bye!")
    } else {
      this.call()
    }
  }

  async call() {
    this.show("Calling...", true)

    try {
      const keyResponse = await fetch(this.keyUrlValue, { method: "POST", headers: this.headers() })
      const data = await keyResponse.json()
      if (!data.key) return this.hangUp(data.error || "The phone line is busy.")

      this.peer = new RTCPeerConnection()

      // The friend's voice
      this.speaker = document.createElement("audio")
      this.speaker.autoplay = true
      this.peer.ontrack = (event) => { this.speaker.srcObject = event.streams[0] }

      // Our microphone
      this.microphone = await navigator.mediaDevices.getUserMedia({ audio: true })
      this.peer.addTrack(this.microphone.getTracks()[0])

      // Messages about the call (what was said, when the friend starts and stops talking)
      this.events = this.peer.createDataChannel("oai-events")
      this.events.addEventListener("message", (event) => this.heard(JSON.parse(event.data)))

      const offer = await this.peer.createOffer()
      await this.peer.setLocalDescription(offer)
      const answer = await fetch(`https://api.openai.com/v1/realtime/calls?model=${data.model}`, {
        method: "POST",
        body: offer.sdp,
        headers: { Authorization: `Bearer ${data.key}`, "Content-Type": "application/sdp" }
      })
      await this.peer.setRemoteDescription({ type: "answer", sdp: await answer.text() })

      this.show("On the call! Just talk.", true)
      this.timeLimit = setTimeout(() => this.hangUp("That's 5 minutes! Call again later."), 5 * 60 * 1000)
    } catch {
      this.hangUp("The call didn't work. Try the microphone button instead!")
    }
  }

  // Something happened in the call
  async heard(event) {
    if (event.type === "output_audio_buffer.started") window.dispatchEvent(new CustomEvent("friend:talking"))
    if (event.type === "output_audio_buffer.stopped") window.dispatchEvent(new CustomEvent("friend:quiet"))

    let line = null
    if (event.type === "conversation.item.input_audio_transcription.completed") line = { role: "user", text: event.transcript }
    if (event.type === "response.output_audio_transcript.done") line = { role: "assistant", text: event.transcript }
    if (!line) return

    // The safety net reads every line
    const response = await fetch(this.lineUrlValue, {
      method: "POST",
      headers: { ...this.headers(), "Content-Type": "application/json" },
      body: JSON.stringify(line)
    })
    const result = await response.json()
    if (result.stop) this.hangUp("The call ended. Look at the chat for a message from your friend.")
  }

  hangUp(message) {
    clearTimeout(this.timeLimit)
    if (this.microphone) this.microphone.getTracks().forEach((track) => track.stop())
    if (this.peer) this.peer.close()
    if (this.speaker) this.speaker.srcObject = null
    this.peer = null
    this.microphone = null
    window.dispatchEvent(new CustomEvent("friend:quiet"))
    if (message) this.show(message, false)
  }

  show(text, onCall) {
    if (this.hasStatusTarget) this.statusTarget.textContent = text
    if (this.hasButtonTarget) {
      this.buttonTarget.textContent = onCall ? "📵 Hang up" : "⚡ Live call"
      this.buttonTarget.classList.toggle("is-on-call", onCall)
    }
  }

  headers() {
    return { "X-CSRF-Token": document.querySelector("meta[name='csrf-token']").content }
  }
}
