import { Controller } from "@hotwired/stimulus"

// 플래시 메시지를 잠시 보여준 뒤 fade out → slide up 으로 없앤다
export default class extends Controller {
    static values = { delay: { type: Number, default: 5000 } }

    connect() {
        this.timer = setTimeout(() => this.dismiss(), this.delayValue)
    }

    disconnect() {
        clearTimeout(this.timer)
    }

    async dismiss() {
        const element = this.element

        if (!window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
            await element.animate({ opacity: 0 }, { duration: 400, easing: "ease", fill: "forwards" }).finished

            const style = getComputedStyle(element)
            element.style.overflow = "hidden"
            await element.animate([
                {
                    height: `${element.offsetHeight}px`,
                    paddingTop: style.paddingTop,
                    paddingBottom: style.paddingBottom,
                    marginTop: style.marginTop,
                    marginBottom: style.marginBottom,
                    borderWidth: style.borderTopWidth
                },
                { height: 0, paddingTop: 0, paddingBottom: 0, marginTop: 0, marginBottom: 0, borderWidth: 0 }
            ], { duration: 300, easing: "ease", fill: "forwards" }).finished
        }

        element.remove()
    }
}
