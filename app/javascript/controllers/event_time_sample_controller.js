import { Controller } from "@hotwired/stimulus"

// 고른 행사 일시 모양을 예시로 보여 준다. 카드에는 "적용"을 눌러야 반영된다
export default class extends Controller {
    static targets = ["select", "clock", "sample"]

    connect() {
        this.show()
    }

    show() {
        const size = this.field("size")?.value
        const color = this.field("color")
        const align = this.field("align")?.value

        this.sampleTargets.forEach((sample) => {
            sample.hidden = sample.dataset.style !== this.selectTarget.value
            sample.classList.toggle("is-clock-hidden", !this.clockTarget.checked)

            const style = sample.querySelector(".event-time").style
            style.fontSize = size ? `calc(${size}px * var(--card-font-scale, 1))` : ""
            // 기본색은 카드 글자색을 따른다
            style.color = color && color.value !== color.dataset.default ? color.value : ""
            style.textAlign = align || ""
        })
    }

    field(name) {
        return this.element.querySelector(`[name="card[event_time_${name}]"]`)
    }
}
