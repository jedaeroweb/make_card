import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static values = { url: String }

    open(event) {
        // 카드 최대 너비(420px)에 여백과 스크롤바 자리를 더한 값
        const width = 480
        const height = 844
        const left = Math.max(0, (window.screen.availWidth - width) / 2)
        const top = Math.max(0, (window.screen.availHeight - height) / 2)
        const features = [
            `width=${width}`,
            `height=${height}`,
            `left=${left}`,
            `top=${top}`,
            "resizable=yes",
            "scrollbars=yes"
        ].join(",")

        const popup = window.open(this.urlValue, "cardPreview", features)

        if (!popup) return

        event.preventDefault()
        popup.focus()
    }
}
