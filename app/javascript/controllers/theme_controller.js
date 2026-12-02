import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["icon", "label"]

    connect() {
        this.sync()
    }

    toggle() {
        const next = document.documentElement.getAttribute("data-bs-theme") === "dark" ? "light" : "dark"

        try {
            localStorage.setItem("theme", next)
        } catch (error) {
        }

        document.documentElement.setAttribute("data-bs-theme", next)
        this.sync()
    }

    sync() {
        const isDark = document.documentElement.getAttribute("data-bs-theme") === "dark"

        this.element.setAttribute("aria-pressed", isDark)
        this.element.setAttribute(
            "aria-label",
            isDark ? this.element.dataset.themeAriaLight : this.element.dataset.themeAriaDark
        )

        this.iconTarget.classList.toggle("bi-moon-stars", !isDark)
        this.iconTarget.classList.toggle("bi-sun", isDark)

        this.labelTarget.textContent = isDark
            ? this.element.dataset.themeLabelLight
            : this.element.dataset.themeLabelDark
    }
}
