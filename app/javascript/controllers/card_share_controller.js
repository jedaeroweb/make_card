import { Controller } from "@hotwired/stimulus"

// 실제 화면 보기 아래의 주소 복사와 QR 코드
export default class extends Controller {
    static targets = ["url", "status"]

    async copy() {
        const { copied, failed } = this.statusTarget.dataset
        this.statusTarget.textContent = (await this.write(this.urlTarget.value)) ? copied : failed
    }

    async write(text) {
        try {
            await navigator.clipboard.writeText(text)
            return true
        } catch {
            // https 가 아니거나 권한이 없으면 주소 칸을 선택해 예전 방식으로 복사한다.
            // 그것도 안 되면 선택된 채로 남아 직접 복사할 수 있다
            this.urlTarget.focus()
            this.urlTarget.select()
            return document.execCommand("copy")
        }
    }

    // 화면 맨 아래라 펼친 QR 코드가 보이도록 내려 준다
    reveal(event) {
        if (event.target.open) event.target.scrollIntoView({ block: "end", behavior: "smooth" })
    }
}
