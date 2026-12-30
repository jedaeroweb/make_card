import { Controller } from "@hotwired/stimulus"

// 헤더를 누르면 본문을 접고 편다. 화살표(.collapse-caret) 방향은 본문 상태에 따라 CSS 가 바꾼다
export default class extends Controller {
    static targets = ["body"]

    toggle() {
        this.bodyTarget.classList.toggle("d-none")
    }
}
