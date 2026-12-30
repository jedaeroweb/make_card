import { Controller } from "@hotwired/stimulus"

// 슬라이더와 숫자 칸을 같은 값으로 맞춘다
export default class extends Controller {
    static targets = ["input"]

    sync({ target }) {
        const value = Number(target.value)
        const allowed = Math.min(Math.max(Math.round(value) || 0, Number(target.min) || 0), Number(target.max))
        this.inputTargets.forEach((input) => {
            // 숫자를 지우고 다시 쓰는 중에는 건드리지 않는다
            if (input !== target || value < 0 || value > Number(target.max)) input.value = allowed
        })
    }
}
