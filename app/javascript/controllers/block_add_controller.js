import { Controller } from "@hotwired/stimulus"

// "추가" 팝업에서 고른 요소가 저장되면 팝업을 닫고, 맨 아래에 새로 생긴 섹션을 보여준다
export default class extends Controller {
    static targets = ["modal"]

    added(event) {
        if (!event.detail.success) return

        this.isAdded = true
        window.bootstrap.Modal.getInstance(this.modalTarget)?.hide()
    }

    reveal() {
        if (!this.isAdded) return

        this.isAdded = false
        // 새 섹션은 다음 화면 갱신 때 그려진다
        requestAnimationFrame(() => {
            const item = document.getElementById("block_forms").lastElementChild
            item.scrollIntoView({ behavior: "smooth", block: "center" })
            item.querySelector(".block-handle")?.focus({ preventScroll: true })
        })
    }
}
