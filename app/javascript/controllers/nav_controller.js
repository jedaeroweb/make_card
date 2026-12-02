import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["drawer", "backdrop", "openButton"]

    connect() {
        this.close()
        this.handleKeydown = this.handleKeydown.bind(this)
        document.addEventListener("keydown", this.handleKeydown)
    }

    disconnect() {
        document.removeEventListener("keydown", this.handleKeydown)
        document.body.classList.remove("overflow-hidden")
    }

    open() {
        this.drawerTarget.removeAttribute("inert")
        this.drawerTarget.classList.add("is-open")
        this.backdropTarget.classList.remove("d-none")
        this.openButtonTarget.setAttribute("aria-expanded", "true")
        document.body.classList.add("overflow-hidden")
    }

    close() {
        this.drawerTarget.setAttribute("inert", "")
        this.drawerTarget.classList.remove("is-open")
        this.backdropTarget.classList.add("d-none")

        if (this.hasOpenButtonTarget) {
            this.openButtonTarget.setAttribute("aria-expanded", "false")
        }

        document.body.classList.remove("overflow-hidden")
    }

    handleKeydown(event) {
        if (event.key === "Escape") this.close()
    }
}
