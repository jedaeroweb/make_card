import { Controller } from "@hotwired/stimulus"

// 고르면 바로 검색한다
export default class extends Controller {
    submit() {
        this.element.requestSubmit()
    }
}
