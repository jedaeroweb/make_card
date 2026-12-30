import { Controller } from "@hotwired/stimulus"

// 너무 큰 이미지는 보내기 전에 빼고 알려 준다. 나머지 이미지는 그대로 올린다
export default class extends Controller {
    static targets = ["message"]
    static values = { max: Number, text: String }

    check(event) {
        const input = event.target
        const files = Array.from(input.files)
        const tooLarge = files.filter((file) => file.size > this.maxValue)

        this.messageTarget.hidden = tooLarge.length === 0
        if (tooLarge.length === 0) return

        const names = tooLarge.map((file) => `${file.name} (${(file.size / 1024 / 1024).toFixed(1)}MB)`)
        this.messageTarget.textContent = `${this.textValue} ${names.join(", ")}`

        const allowed = new DataTransfer()
        files.filter((file) => !tooLarge.includes(file)).forEach((file) => allowed.items.add(file))
        input.files = allowed.files
    }
}
