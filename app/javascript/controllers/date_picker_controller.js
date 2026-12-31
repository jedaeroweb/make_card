import { Controller } from "@hotwired/stimulus"

const pad = (number) => String(number).padStart(2, "0")
const toKey = (date) => `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`
const fromKey = (key) => {
    const [year, month, day] = key.split("-").map(Number)
    return new Date(year, month - 1, day)
}
const addDays = (date, days) => new Date(date.getFullYear(), date.getMonth(), date.getDate() + days)

// datetime-local 입력을 달력 + 시간 입력으로 대체한다.
// 실제 값은 원래 입력(input 타깃)에 그대로 저장되며, JS가 없으면 원래 입력이 보인다.
export default class extends Controller {
    static targets = ["input", "picker", "month", "weekdays", "days", "time", "error", "pastWarning"]

    connect() {
        this.locale = document.documentElement.lang || "ko"

        const [date, time] = this.inputTarget.value.split("T")
        this.selectedKey = date || null
        if (time) this.timeTarget.value = time.slice(0, 5)

        // 처음 보여 줄 달과 화살표 키로 이동할 때 기준이 되는 날짜. 고른 날짜가 없으면 내일
        this.focusedKey = this.selectedKey || toKey(addDays(new Date(), 1))

        this.inputTarget.classList.add("visually-hidden")
        this.inputTarget.tabIndex = -1
        this.pickerTarget.hidden = false

        this.renderWeekdays()
        this.render()
        this.updatePastWarning()
    }

    prevMonth() {
        this.moveMonth(-1)
    }

    nextMonth() {
        this.moveMonth(1)
    }

    select(event) {
        this.selectedKey = event.currentTarget.dataset.date
        this.focusedKey = this.selectedKey
        this.updateInput()
        this.render()
        this.focusDay()
    }

    updateInput() {
        const time = this.timeTarget.value
        this.inputTarget.value = this.selectedKey && time ? `${this.selectedKey}T${time}` : ""
        this.inputTarget.dispatchEvent(new Event("change", { bubbles: true }))

        if (this.inputTarget.value) this.errorTarget.textContent = ""
        this.updatePastWarning()
    }

    // 지난 일시도 고를 수 있고, 알려 주기만 한다
    updatePastWarning() {
        const value = this.inputTarget.value
        this.pastWarningTarget.hidden = !value || new Date(value) >= new Date()
    }

    // 숨겨진 입력에는 브라우저 말풍선을 띄울 수 없으므로 달력 아래에 표시한다
    showError(event) {
        event.preventDefault()
        this.errorTarget.textContent = this.inputTarget.validationMessage

        if (this.selectedKey && !this.timeTarget.value) {
            this.timeTarget.focus()
        } else {
            this.focusDay()
        }
    }

    focusDay() {
        this.daysTarget.querySelector('[tabindex="0"]')?.focus()
    }

    navigate(event) {
        const current = fromKey(this.focusedKey)
        const column = (current.getDay() - this.firstDay + 7) % 7
        let target

        switch (event.key) {
            case "ArrowLeft": target = addDays(current, -1); break
            case "ArrowRight": target = addDays(current, 1); break
            case "ArrowUp": target = addDays(current, -7); break
            case "ArrowDown": target = addDays(current, 7); break
            case "Home": target = addDays(current, -column); break
            case "End": target = addDays(current, 6 - column); break
            case "PageUp": target = this.shiftMonth(current, -1); break
            case "PageDown": target = this.shiftMonth(current, 1); break
            default: return
        }

        event.preventDefault()
        this.focusedKey = toKey(target)
        this.render()
        this.focusDay()
    }

    moveMonth(offset) {
        this.focusedKey = toKey(this.shiftMonth(fromKey(this.focusedKey), offset))
        this.render()
    }

    // 1월 31일 → 2월처럼 없는 날짜는 그 달의 마지막 날로 맞춘다
    shiftMonth(date, offset) {
        const lastDay = new Date(date.getFullYear(), date.getMonth() + offset + 1, 0)
        return new Date(lastDay.getFullYear(), lastDay.getMonth(), Math.min(date.getDate(), lastDay.getDate()))
    }

    get firstDay() {
        const locale = new Intl.Locale(this.locale)
        const weekInfo = locale.getWeekInfo?.() ?? locale.weekInfo
        return (weekInfo?.firstDay ?? 7) % 7
    }

    renderWeekdays() {
        const format = new Intl.DateTimeFormat(this.locale, { weekday: "short" })

        this.weekdaysTarget.replaceChildren(...Array.from({ length: 7 }, (_, index) => {
            // 2023-01-01은 일요일
            const date = new Date(2023, 0, 1 + this.firstDay + index)
            const cell = document.createElement("span")
            cell.textContent = format.format(date)
            cell.classList.toggle("is-sunday", date.getDay() === 0)
            cell.classList.toggle("is-saturday", date.getDay() === 6)
            return cell
        }))
    }

    render() {
        const focused = fromKey(this.focusedKey)
        const first = new Date(focused.getFullYear(), focused.getMonth(), 1)
        const dayCount = new Date(focused.getFullYear(), focused.getMonth() + 1, 0).getDate()
        const labelFormat = new Intl.DateTimeFormat(this.locale, { dateStyle: "full" })

        this.monthTarget.textContent = new Intl.DateTimeFormat(this.locale, {
            year: "numeric",
            month: "long"
        }).format(first)

        const days = Array.from({ length: dayCount }, (_, index) => {
            const date = addDays(first, index)
            const key = toKey(date)
            const selected = key === this.selectedKey
            const button = document.createElement("button")

            button.type = "button"
            button.className = "date-picker-day"
            button.textContent = index + 1
            button.dataset.date = key
            button.dataset.action = "date-picker#select"
            button.tabIndex = key === this.focusedKey ? 0 : -1
            button.setAttribute("aria-label", labelFormat.format(date))
            button.setAttribute("aria-pressed", selected)
            button.classList.toggle("is-selected", selected)
            button.classList.toggle("is-sunday", date.getDay() === 0)
            button.classList.toggle("is-saturday", date.getDay() === 6)
            return button
        })

        days[0].style.gridColumnStart = ((first.getDay() - this.firstDay + 7) % 7) + 1
        this.daysTarget.replaceChildren(...days)
    }
}
