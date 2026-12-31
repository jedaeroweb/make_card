import { Controller } from "@hotwired/stimulus"

// 사진 영역: 고른 사진은 영역에만 먼저 보여 주고, 적용을 눌러야 올라간다 (갤러리는 gallery-upload)
export default class extends Controller {
    static targets = ["input", "current", "pending", "image", "name", "progress"]

    connect() {
        this.show(this.inputTarget.files[0])
    }

    disconnect() {
        // 영역을 끌어 옮길 때도 잠시 떨어졌다 붙으므로, 정말 사라졌을 때만 정리한다
        setTimeout(() => {
            if (!this.element.isConnected) this.revoke()
        })
    }

    // 고른 사진을 지금 사진 자리에 보여 준다
    pick() {
        const file = this.inputTarget.files[0]
        if (file || !this.file) return this.show(file)

        // 파일 창을 취소했거나 너무 큰 사진이라 빠졌으면 앞에서 고른 사진을 그대로 둔다
        const files = new DataTransfer()
        files.items.add(this.file)
        this.inputTarget.files = files.files
    }

    // 고른 사진을 빼고 저장되어 있는 사진으로 돌아간다
    unpick() {
        if (this.inputTarget.disabled) return

        this.inputTarget.value = ""
        this.show(null)
        this.inputTarget.focus()
    }

    show(file) {
        if (file && file === this.file) return

        this.revoke()
        this.file = file
        if (file) {
            this.url = URL.createObjectURL(file)
            this.imageTarget.src = this.url
            this.nameTarget.textContent = file.name
        }
        this.pendingTarget.hidden = !file
        this.currentTarget.hidden = !!file
    }

    revoke() {
        if (this.url) URL.revokeObjectURL(this.url)
        this.url = null
    }

    // 사진을 올리는 동안 빙빙 도는 표시를 보여 준다
    start() {
        if (!this.file) return

        this.progressTarget.hidden = false
        this.inputTarget.disabled = true
    }

    // 실패하면 고른 사진이 남아 있어 다시 적용할 수 있다. 성공하면 폼이 새로 그려진다
    finish(event) {
        if (event.detail.success) return

        this.progressTarget.hidden = true
        this.inputTarget.disabled = false
    }
}
