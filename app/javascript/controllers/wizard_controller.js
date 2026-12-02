import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = [
        "step",
        "stepName",
        "stepLabel",
        "progressBar",
        "prevButton",
        "nextButton",
        "submitButton",
        "titleInput",
        "eventTimeInput",
        "placeInput",
        "zipcodeInput",
        "addressInput",
        "addressDetailInput",
        "summaryTitle",
        "summaryEventTime",
        "summaryPlace",
        "summaryAddress"
    ]

    connect() {
        this.index = 0
        this.render()
    }

    next() {
        if (!this.validateCurrentStep()) return

        this.goTo(this.index + 1)
    }

    prev() {
        this.goTo(this.index - 1)
    }

    keydown(event) {
        if (event.key !== "Enter" || event.target.tagName === "TEXTAREA") return
        if (event.target.tagName === "BUTTON") return

        event.preventDefault()

        if (this.index === this.stepTargets.length - 1) {
            this.submitButtonTarget.click()
        } else {
            this.next()
        }
    }

    goTo(index) {
        this.index = Math.max(0, Math.min(index, this.stepTargets.length - 1))
        this.render()
    }

    validateCurrentStep() {
        const inputs = this.stepTargets[this.index].querySelectorAll("input, select, textarea")

        for (const input of inputs) {
            if (!input.checkValidity()) {
                input.reportValidity()
                return false
            }
        }

        return true
    }

    render() {
        this.stepTargets.forEach((step, index) => {
            step.classList.toggle("d-none", index !== this.index)

            step.querySelectorAll("input, select, textarea").forEach((input) => {
                if (input.dataset.wizardRequired === "true") {
                    input.required = index === this.index
                }
            })
        })

        this.prevButtonTarget.classList.toggle("invisible", this.index === 0)
        this.nextButtonTarget.classList.toggle("d-none", this.index === this.stepTargets.length - 1)
        this.submitButtonTarget.classList.toggle("d-none", this.index !== this.stepTargets.length - 1)

        if (this.hasStepNameTarget) {
            this.stepNameTarget.textContent = this.stepTargets[this.index].dataset.wizardLabel
        }

        if (this.hasStepLabelTarget) {
            this.stepLabelTarget.textContent = this.index + 1
        }

        if (this.hasProgressBarTarget) {
            const percentage = ((this.index + 1) / this.stepTargets.length) * 100
            this.progressBarTarget.style.width = `${percentage}%`
            this.progressBarTarget.parentElement.setAttribute("aria-valuenow", Math.round(percentage))
        }

        if (this.index === this.stepTargets.length - 1) {
            this.updateSummary()
        }
    }

    updateSummary() {
        const notEntered = this.notEnteredValue

        this.summaryTitleTarget.textContent = this.inputValue("titleInput") || notEntered
        this.summaryEventTimeTarget.textContent = this.formatDateTime(this.inputValue("eventTimeInput"))
        this.summaryPlaceTarget.textContent = this.inputValue("placeInput") || notEntered

        const address = [
            this.inputValue("zipcodeInput"),
            this.inputValue("addressInput"),
            this.inputValue("addressDetailInput")
        ].filter(Boolean).join(" ")

        this.summaryAddressTarget.textContent = address || notEntered
    }

    get notEnteredValue() {
        return this.element.dataset.wizardNotEntered || "Not entered"
    }

    inputValue(name) {
        return this[`${name}Target`].value.trim()
    }

    formatDateTime(value) {
        if (!value) return this.notEnteredValue

        const date = new Date(value)
        if (Number.isNaN(date.getTime())) return value

        return date.toLocaleString(document.documentElement.lang || "en", {
            year: "numeric",
            month: "long",
            day: "numeric",
            hour: "2-digit",
            minute: "2-digit"
        })
    }
}
