import { Controller } from "@hotwired/stimulus"
import { startCountdown } from "countdown"

export default class extends Controller {
    connect() {
        this.stop = startCountdown(this.element)
    }

    disconnect() {
        this.stop()
    }
}
