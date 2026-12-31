// 행사까지 남은 시간(countdown)과 D-day 를 채운다. 멈추는 함수를 돌려준다.
// 내려받은 카드(CardArchive)에도 이 파일을 그대로 넣으므로 다른 파일을 import 하지 않는다
export function startCountdown(element) {
    const { countdown, at, date, timeZone } = element.dataset
    const DAY = 86400000

    // 보는 사람이 있는 곳이 아니라 행사 시간대의 오늘과 비교한다
    const daysLeft = () => {
        const today = new Intl.DateTimeFormat("en-CA", { timeZone, year: "numeric", month: "2-digit", day: "2-digit" }).format(new Date())
        return Math.round((Date.parse(date) - Date.parse(today)) / DAY)
    }

    const update = () => {
        if (countdown === "dday") {
            const days = daysLeft()
            element.querySelector("[data-dday]").textContent = days === 0 ? "D-DAY" : days > 0 ? `D-${days}` : `D+${-days}`
            return
        }

        // 시각을 숨긴 카드는 at 이 없어 날짜로만 센다. 행사 당일은 0일이다
        const left = at ? Date.parse(at) - Date.now() : daysLeft() * DAY
        const started = at ? left <= 0 : left < 0
        const seconds = Math.max(Math.floor(left / 1000), 0)
        const values = {
            days: Math.floor(seconds / 86400),
            hours: Math.floor(seconds / 3600) % 24,
            minutes: Math.floor(seconds / 60) % 60,
            seconds: seconds % 60
        }
        element.querySelectorAll("[data-unit]").forEach((unit) => {
            const value = values[unit.dataset.unit]
            unit.textContent = unit.dataset.unit === "days" ? value : String(value).padStart(2, "0")
        })
        element.querySelector("[data-units]").hidden = started
        element.querySelector("[data-started]").hidden = !started
    }

    update()
    const timer = setInterval(update, 1000)
    return () => clearInterval(timer)
}
