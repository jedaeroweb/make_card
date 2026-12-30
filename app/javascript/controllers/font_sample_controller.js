import { Controller } from "@hotwired/stimulus"

// 고른 글꼴로 예시 문장을 보여 준다. 카드에는 "적용"을 눌러야 반영된다
export default class extends Controller {
    static targets = ["select", "sample", "scale"]

    connect() {
        this.resize()
        this.show()
    }

    // 글자 크기(%)도 예시에 보여 준다
    resize() {
        const { value, min, max } = this.scaleTarget
        const scale = Math.min(Math.max(Number(value) || 100, Number(min)), Number(max))
        this.sampleTarget.style.setProperty("--card-font-scale", scale / 100)
    }

    async show() {
        const option = this.selectTarget.selectedOptions[0]
        const { url, family } = option?.dataset || {}
        if (!url) {
            this.sampleTarget.hidden = true
            return
        }

        // 글꼴을 다 받은 뒤에 바꿔서, 다른 글꼴로 잠깐 보이지 않게 한다
        const loaded = await this.load(url, family)
        if (option !== this.selectTarget.selectedOptions[0]) return // 그 사이 다른 글꼴을 골랐다

        this.sampleTarget.style.fontFamily = family
        this.sampleTarget.hidden = !loaded
    }

    async load(url, family) {
        try {
            if (!Array.from(document.styleSheets).some((sheet) => sheet.href === url)) await this.addStylesheet(url)
            const faces = await document.fonts.load(`1rem ${family}`, this.sampleTarget.textContent)
            return faces.length > 0
        } catch (error) {
            console.warn("font sample:", error?.message || url)
            return false
        }
    }

    addStylesheet(url) {
        return new Promise((resolve, reject) => {
            const link = document.createElement("link")
            link.rel = "stylesheet"
            link.href = url
            link.onload = resolve
            link.onerror = () => {
                link.remove()
                reject(new Error(`could not load ${url}`))
            }
            document.head.append(link)
        })
    }
}
