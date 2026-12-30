import { Controller } from "@hotwired/stimulus"

// 블록 "사용/비사용" 스위치: 저장하고 미리보기(#preview)에서 보이거나 숨긴다
export default class extends Controller {
    static targets = ["input", "label"]
    static values = { url: String, onLabel: String, offLabel: String }

    // 헤더 클릭(접기/펼치기)으로 번지지 않게
    stop(event) {
        event.stopPropagation()
    }

    async toggle() {
        const enabled = this.inputTarget.checked
        this.syncLabel(enabled)
        if (!this.urlValue) return

        this.inputTarget.disabled = true
        try {
            const response = await fetch(this.urlValue, {
                method: "PATCH",
                headers: {
                    Accept: "text/vnd.turbo-stream.html",
                    "Content-Type": "application/x-www-form-urlencoded",
                    "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || ""
                },
                body: new URLSearchParams({ enabled })
            })
            if (!response.ok) throw new Error(`HTTP ${response.status}`)

            window.Turbo.renderStreamMessage(await response.text())
        } catch (error) {
            // 저장 실패 시 원래 상태로 되돌린다
            this.inputTarget.checked = !enabled
            this.syncLabel(!enabled)
        } finally {
            this.inputTarget.disabled = false
        }
    }

    // 아이콘은 체크 상태에 따라 CSS 가 바꾸고, 여기서는 툴팁만 맞춘다
    syncLabel(enabled) {
        this.labelTarget.title = enabled ? this.onLabelValue : this.offLabelValue
    }
}
