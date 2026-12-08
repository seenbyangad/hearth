import { Controller } from "@hotwired/stimulus"

// Reading a picture book: one page at a time, ◀ ▶ to turn the pages,
// and "Read it to me" plays each page in the friend's voice, turning the page by itself.
export default class extends Controller {
  static targets = ["page", "counter", "previous", "next", "readButton"]

  connect() {
    this.current = 0
    this.show()
  }

  disconnect() {
    this.stopReading()
  }

  // A page was added or swapped live (its picture arrived): keep showing the right page
  pageTargetConnected() {
    this.show()
  }

  previous() {
    this.stopReading()
    if (this.current > 0) this.current -= 1
    this.show()
  }

  next() {
    this.stopReading()
    if (this.current < this.pageTargets.length - 1) this.current += 1
    this.show()
  }

  show() {
    this.pageTargets.forEach((page, index) => page.classList.toggle("is-current", index === this.current))
    if (this.hasCounterTarget) this.counterTarget.textContent = `Page ${this.current + 1} of ${this.pageTargets.length}`
    if (this.hasPreviousTarget) this.previousTarget.disabled = this.current === 0
    if (this.hasNextTarget) this.nextTarget.disabled = this.current >= this.pageTargets.length - 1
  }

  // Reads this page, then turns to the next one and reads it, until the end
  readAloud() {
    if (this.audio) return this.stopReading()

    const src = this.pageTargets[this.current]?.dataset.audio
    if (!src) return this.stopReading() // this page has no voice (it couldn't be recorded)

    this.audio = new Audio(src)
    this.readButtonTarget.textContent = "⏸ Stop"
    window.dispatchEvent(new CustomEvent("friend:talking"))

    this.audio.addEventListener("ended", () => {
      this.audio = null
      if (this.current < this.pageTargets.length - 1) {
        this.current += 1
        this.show()
        this.pause = setTimeout(() => this.readAloud(), 700) // a little pause to look at the picture
      } else {
        this.stopReading()
      }
    })
    this.audio.play().catch(() => this.stopReading())
  }

  stopReading() {
    clearTimeout(this.pause) // also cancel "read the next page" if we were between two pages
    if (this.audio) this.audio.pause()
    this.audio = null
    if (this.hasReadButtonTarget) this.readButtonTarget.textContent = "🔊 Read it to me"
    window.dispatchEvent(new CustomEvent("friend:quiet"))
  }
}
