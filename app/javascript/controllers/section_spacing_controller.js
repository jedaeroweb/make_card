import { Controller } from "@hotwired/stimulus"

const SIDES = ["Top", "Right", "Bottom", "Left"]
const GAP = 12

// 미리보기에서 영역을 누르면 여백 팝업을 띄운다. 값을 바꾸면 바로 보여주고, "적용"을 눌러야 저장한다.
// 공통값(스타일 섹션)은 CSS 변수로 적용되고, 영역의 data-spacing 에는 공통값과 다른 것만 들어 있다
export default class extends Controller {
    static targets = ["section", "common", "panel", "label", "error", "submit"]

    // 순서 변경·숨기기·삭제로 고치던 영역이 바뀌면 닫는다
    sectionTargetDisconnected(section) {
        if (section === this.section) this.close()
    }

    // 스타일 섹션에서 공통값을 바꾸면 열려 있던 팝업의 값은 예전 것이므로 닫는다
    commonTargetConnected(style) {
        this.close()
        // "모든 영역에 똑같이 적용"이면 영역마다 정한 값도 버린다
        if ("spacingCleared" in style.dataset) {
            this.sectionTargets.forEach((section) => {
                section.dataset.spacing = "{}"
                this.paint(section, {})
            })
        }
    }

    open(event) {
        // 갤러리 사진 링크 등으로 이동하지 않게
        event.preventDefault()
        const section = event.currentTarget
        if (section === this.section) return

        this.close()
        this.section = section
        section.classList.add("is-selected")
        this.labelTarget.textContent = section.dataset.spacingLabel
        this.errorTarget.hidden = true
        this.fill({ ...this.common, ...JSON.parse(section.dataset.spacing) })
        this.panelTarget.hidden = false
        this.place()
        this.numbers[0].focus({ preventScroll: true })
    }

    // 저장하지 않은 값은 되돌린다
    close() {
        const section = this.section
        if (!section) return

        this.section = null
        this.panelTarget.hidden = true
        section.classList.remove("is-selected")
        this.paint(section, JSON.parse(section.dataset.spacing))
        section.querySelector(".card-section-button").focus({ preventScroll: true })
    }

    // 고치는 값을 미리보기에 반영한다
    change() {
        this.paint(this.section, this.overrides)
    }

    // 이 영역에서 따로 정한 값을 버리고 공통값으로 돌린다
    reset() {
        this.fill(this.common)
        this.paint(this.section, {})
    }

    async save(event) {
        event.preventDefault()
        const section = this.section
        const overrides = this.overrides
        this.submitTarget.disabled = true
        this.errorTarget.hidden = true

        try {
            const response = await fetch(section.dataset.spacingUrl, {
                method: "PATCH",
                headers: { "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || "" },
                body: new URLSearchParams(this.values)
            })
            if (!response.ok) throw new Error(`HTTP ${response.status}`)

            section.dataset.spacing = JSON.stringify(overrides)
            if (section === this.section) this.close()
        } catch (error) {
            console.warn("section spacing:", error.message)
            if (section === this.section) this.errorTarget.hidden = false
        } finally {
            this.submitTarget.disabled = false
        }
    }

    fill(spacing) {
        this.inputs.forEach((input) => { input.value = spacing[input.dataset.key] || 0 })
    }

    // cards_helper 의 section_spacing_style 과 같은 방식: 바깥 div 가 margin, 안쪽 div 가 padding
    paint(section, overrides) {
        SIDES.forEach((side) => {
            const margin = overrides[`margin_${side.toLowerCase()}`]
            const padding = overrides[`padding_${side.toLowerCase()}`]
            section.style[`padding${side}`] = margin === undefined ? "" : `${margin}px`
            section.firstElementChild.style[`padding${side}`] = padding === undefined ? "" : `${padding}px`
        })
    }

    // 넓은 화면은 누른 영역 옆에, 좁은 화면은 아래쪽에 고정해 띄운다(CSS)
    place() {
        const panel = this.panelTarget
        const section = this.section.getBoundingClientRect()
        const base = this.element.getBoundingClientRect()

        if (getComputedStyle(panel).position === "fixed") {
            panel.style.top = panel.style.left = ""
            window.scrollBy({ top: section.top - GAP, behavior: "smooth" })
            return
        }

        const lowest = window.innerHeight - panel.offsetHeight - GAP
        const top = Math.max(Math.min(Math.max(section.top, GAP), lowest), GAP)
        panel.style.top = `${top - base.top}px`
        panel.style.left = `${section.right - base.left + GAP * 2}px`
    }

    get inputs() {
        return Array.from(this.panelTarget.querySelectorAll("input[data-key]"))
    }

    get numbers() {
        return this.inputs.filter((input) => input.type === "number")
    }

    get values() {
        return Object.fromEntries(this.numbers.map((input) => [input.dataset.key, Number(input.value) || 0]))
    }

    get common() {
        const style = getComputedStyle(this.sectionTarget)
        return Object.fromEntries(this.numbers.map(({ dataset: { key } }) => (
            [key, parseInt(style.getPropertyValue(`--section-${key.replace("_", "-")}`)) || 0]
        )))
    }

    get overrides() {
        const common = this.common
        return Object.fromEntries(Object.entries(this.values).filter(([key, value]) => value !== common[key]))
    }
}
