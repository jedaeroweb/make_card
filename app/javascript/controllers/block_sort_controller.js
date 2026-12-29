import { Controller } from "@hotwired/stimulus"
import Sortable from "sortablejs"

// 블록이나 메인 항목을 끌어서 순서를 바꾼다. 미리보기(#preview)에 바로 반영하고 서버에 저장한다
export default class extends Controller {
    static targets = ["item"]
    static values = {
        url: String,
        param: { type: String, default: "block_ids" },
        preview: { type: String, default: "card_blocks" }, // 미리보기에서 순서를 맞출 요소의 id
        previewPrefix: { type: String, default: "preview_card_block_" }
    }

    connect() {
        if (this.sortable) return // 자리만 옮겨진 경우

        this.savedIds = this.ids
        this.saving = Promise.resolve()
        this.sortable = Sortable.create(this.element, {
            // 메인 항목 목록이 블록 목록 안에 들어 있으므로 바로 아래 항목만 다룬다
            draggable: ">[data-block-sort-target='item']",
            handle: ".block-handle",
            animation: 150,
            // 브라우저 기본 드래그를 쓰면 본문 편집기(Trix)가 끌어온 것을 받을 수 있다
            forceFallback: true,
            fallbackTolerance: 3,
            ghostClass: "block-sort-ghost",
            onChoose: ({ item }) => this.markEditors(item, true),
            onUnchoose: ({ item }) => this.markEditors(item, false),
            onStart: ({ item }) => {
                this.markEditors(item, false)
                this.keepToolbars()
                this.collapse(item)
            },
            onEnd: ({ item }) => {
                this.expand(item)
                this.commit()
            }
        })
    }

    disconnect() {
        // 메인을 끌면 그 안의 항목 목록도 잠시 떨어졌다 붙는다. 이때 destroy 하면 진행 중인 끌기가 끊기므로
        // 화면에서 정말 사라졌을 때만 정리한다
        setTimeout(() => {
            if (this.element.isConnected) return
            this.sortable?.destroy()
            this.sortable = null
        })
    }

    // 헤더 클릭(접기/펼치기)으로 번지지 않게
    stop(event) {
        event.stopPropagation()
    }

    // 손잡이에 포커스를 두고 위/아래 화살표로도 옮길 수 있다
    move(event) {
        const offset = { ArrowUp: -1, ArrowDown: 1 }[event.key]
        if (!offset) return
        event.preventDefault()

        const handle = event.currentTarget
        const ids = this.ids
        const from = ids.indexOf(handle.closest("[data-block-sort-target='item']").dataset.blockId)
        const to = from + offset
        if (to < 0 || to >= ids.length) return

        ids.splice(to, 0, ids.splice(from, 1)[0])
        this.arrange(ids)
        handle.focus()
        this.commit()
    }

    commit() {
        const ids = this.ids
        this.arrangePreview(ids)
        // 연달아 옮겨도 순서대로 저장되게 한 번에 하나씩 보낸다
        this.saving = this.saving.then(() => this.save(ids))
    }

    async save(ids) {
        if (ids.join() === this.savedIds.join()) return

        const body = new URLSearchParams()
        ids.forEach((id) => body.append(`${this.paramValue}[]`, id))

        try {
            const response = await fetch(this.urlValue, {
                method: "PATCH",
                headers: { "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || "" },
                body
            })
            if (!response.ok) throw new Error(`HTTP ${response.status}`)
            this.savedIds = ids
        } catch (error) {
            // 저장 실패 시 마지막으로 저장된 순서로 되돌린다
            console.warn("block sort:", error.message)
            this.arrange(this.savedIds)
            this.arrangePreview(this.savedIds)
        }
    }

    // 끄는 동안 블록 본문을 접는다(CSS). 위쪽 블록이 접히면 목록이 포인터에서 멀어지므로,
    // 스크롤을 옮기고 모자란 만큼은 위에 여백을 둬서 잡은 항목을 제자리에 둔다
    collapse(item) {
        const top = item.getBoundingClientRect().top
        this.element.style.minHeight = `${this.element.offsetHeight}px`
        this.element.classList.add("is-sorting")
        const rest = this.scrollBack(item, top)
        if (rest > 0) this.element.style.paddingTop = `${rest}px`
    }

    expand(item) {
        const top = item.getBoundingClientRect().top
        this.element.classList.remove("is-sorting")
        this.element.style.minHeight = ""
        this.element.style.paddingTop = ""
        this.scrollBack(item, top)
    }

    // item 이 화면에서 top 위치에 오도록 스크롤하고, 못 맞춘 거리를 돌려준다
    scrollBack(item, top) {
        window.scrollBy({ top: item.getBoundingClientRect().top - top, behavior: "instant" })
        return top - item.getBoundingClientRect().top
    }

    // 끄는 동안 따라다니는 복제본에서 편집기가 켜지면 원본의 입력값을 건드린다.
    // 이 속성이 있으면 Trix 가 초기화하지 않으므로, 복제되는 순간에만 붙여 둔다
    markEditors(item, marked) {
        item.querySelectorAll("trix-editor").forEach((editor) => {
            editor.toggleAttribute("data-trix-internal", marked)
        })
    }

    // Trix 는 자리를 옮기면 자기가 만든 도구 모음을 지우고 다시 만들지 않는다. 지우지 않게 연결을 끊어 둔다
    keepToolbars() {
        this.element.querySelectorAll("trix-editor").forEach((editor) => { editor.internalToolbar = null })
    }

    get ids() {
        return this.itemTargets.map((item) => item.dataset.blockId)
    }

    arrange(ids) {
        this.keepToolbars()
        const items = new Map(this.itemTargets.map((item) => [item.dataset.blockId, item]))
        this.reorder(this.element, ids.map((id) => items.get(id)))
    }

    arrangePreview(ids) {
        const container = document.getElementById(this.previewValue)
        if (!container) return
        this.reorder(container, ids.map((id) => document.getElementById(`${this.previewPrefixValue}${id}`)))
    }

    // 제자리에 있는 요소는 건드리지 않는다 (지도·편집기가 다시 만들어지지 않게)
    reorder(container, elements) {
        elements.filter(Boolean).forEach((element, index) => {
            const current = container.children[index]
            if (current !== element) container.insertBefore(element, current || null)
        })
    }
}
