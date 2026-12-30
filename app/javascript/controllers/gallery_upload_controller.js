import { Controller } from "@hotwired/stimulus"
import Sortable from "sortablejs"

const ITEM = ".picture-edit-item, .picture-pending-item"

export default class extends Controller {
    static targets = ["input", "progress", "progressText", "overLimit", "list", "template"]
    static values = { text: String, max: Number, overText: String }

    connect() {
        if (this.sortable) return // 갤러리 영역의 자리만 옮겨진 경우

        // 순서는 화면에 놓인 대로 picture_order[] 로 보내져, 적용할 때 저장된다
        this.sortable = Sortable.create(this.listTarget, {
            draggable: ITEM,
            handle: "img, .picture-sort-handle",
            animation: 150,
            forceFallback: true,
            fallbackTolerance: 3,
            // 손가락으로는 잠깐 누르고 있어야 끌리게 해, 사진 위에서도 화면을 넘길 수 있다
            delay: 200,
            delayOnTouchOnly: true,
            ghostClass: "block-sort-ghost",
            onEnd: () => this.syncFiles()
        })
    }

    disconnect() {
        // 갤러리 영역을 끌어 옮길 때도 잠시 떨어졌다 붙으므로, 정말 사라졌을 때만 정리한다
        setTimeout(() => {
            if (this.element.isConnected) return
            this.sortable?.destroy()
            this.sortable = null
        })
    }

    // 적용하고 나면 파일 선택 칸이 새로 그려지므로, 고른 사진도 비우고 다시 시작한다
    inputTargetConnected(input) {
        if (this.currentInput === input) return

        this.currentInput = input
        this.pendingItems.forEach((item) => this.removePending(item))
        this.hideProgress()
    }

    // 고른 사진을 목록 끝에 바로 보여 준다. 여러 번 나눠 골라도 앞에서 고른 사진에 더해진다
    pick() {
        const key = (file) => [file.name, file.size, file.lastModified].join("/")
        const known = new Set(this.pendingItems.map((item) => key(item.file)))

        Array.from(this.inputTarget.files).filter((file) => !known.has(key(file))).forEach((file) => {
            const item = this.templateTarget.content.firstElementChild.cloneNode(true)
            item.file = file
            item.querySelector("img").src = URL.createObjectURL(file)
            item.querySelector("[data-name]").textContent = file.name
            this.listTarget.append(item)
        })
        this.syncFiles()
    }

    // 적용하기 전에 고른 사진 한 장을 뺀다
    unpick(event) {
        if (this.inputTarget.disabled) return

        this.removePending(event.target.closest(".picture-pending-item"))
        this.syncFiles()
        this.checkCount(event)
    }

    removePending(item) {
        // 끄는 동안 만들어지는 복제본에는 file 이 없다. 원본이 쓰는 주소를 지우지 않는다
        if (item.file) URL.revokeObjectURL(item.querySelector("img").src)
        item.remove()
    }

    // 손잡이에 포커스를 두고 화살표로 옮긴다
    move(event) {
        const offset = { ArrowLeft: -1, ArrowUp: -1, ArrowRight: 1, ArrowDown: 1 }[event.key]
        if (!offset) return
        event.preventDefault()

        const handle = event.currentTarget
        const item = handle.closest(ITEM)
        const items = Array.from(this.listTarget.querySelectorAll(ITEM))
        const other = items[items.indexOf(item) + offset]
        if (!other) return

        offset < 0 ? other.before(item) : other.after(item)
        handle.focus()
        this.syncFiles()
    }

    // 올릴 파일도 화면에 놓인 순서와 맞춘다
    syncFiles() {
        const files = new DataTransfer()
        this.pendingItems.forEach((item) => files.items.add(item.file))
        this.inputTarget.files = files.files
    }

    get pendingItems() {
        return Array.from(this.listTarget.querySelectorAll(".picture-pending-item"))
    }

    // 삭제로 표시한 사진을 빼고 최대 장수를 넘으면 알려 주고, 적용도 막는다
    checkCount(event) {
        const added = this.inputTarget.files.length
        const kept = this.element.querySelectorAll(".picture-edit-item:not(:has(.btn-check:checked))").length
        const over = added > 0 ? kept + added - this.maxValue : 0

        this.overLimitTarget.hidden = over <= 0
        if (over <= 0) return

        this.overLimitTarget.textContent = this.overTextValue.replace("OVER", over)
        if (event.type === "submit") event.preventDefault()
    }

    // 사진을 올리는 동안 빙빙 도는 표시를 보여 준다
    start() {
        const count = this.inputTarget.files.length
        if (count === 0) return

        this.progressTextTarget.textContent = this.textValue.replace("COUNT", count)
        this.progressTarget.hidden = false
        this.inputTarget.disabled = true
    }

    // 실패하면 바로 걷는다. 고른 파일은 남아 있어 다시 적용할 수 있다.
    // 성공하면 새 목록이 그려질 때(inputTargetConnected) 걷어, 예전 목록이 잠깐 보이지 않게 한다
    finish(event) {
        if (!event.detail.success) this.hideProgress()
    }

    hideProgress() {
        this.progressTarget.hidden = true
        this.inputTarget.disabled = false
    }
}
