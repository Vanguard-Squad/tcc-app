import { Controller } from "@hotwired/stimulus"
import { submitCheckin } from "lib/checkin_queue"

// Check-ins manuais usam um identificador estável para que uma resposta perdida
// possa ser reenviada sem avançar a etapa seguinte.
export default class extends Controller {
  static values = { onlineOnly: Boolean }

  submit(event) {
    event.preventDefault()
    this.stampTime()
    this.stampEventId()

    submitCheckin({
      url: this.element.action,
      fields: [ ...new FormData(this.element).entries() ],
      onlineOnly: this.onlineOnlyValue
    })
  }

  stampTime() {
    let input = this.element.querySelector("input[name=recorded_at]")
    if (!input) {
      input = document.createElement("input")
      input.type = "hidden"
      input.name = "recorded_at"
      this.element.appendChild(input)
    }
    input.value = new Date().toISOString()
  }

  stampEventId() {
    let input = this.element.querySelector("input[name=event_id]")
    if (!input) {
      input = document.createElement("input")
      input.type = "hidden"
      input.name = "event_id"
      this.element.appendChild(input)
    }

    if (!input.value) input.value = this.uuid()
  }

  uuid() {
    if (crypto.randomUUID) return crypto.randomUUID()

    const bytes = crypto.getRandomValues(new Uint8Array(16))
    bytes[6] = (bytes[6] & 0x0f) | 0x40
    bytes[8] = (bytes[8] & 0x3f) | 0x80
    const hex = [ ...bytes ].map(byte => byte.toString(16).padStart(2, "0")).join("")
    return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`
  }
}
