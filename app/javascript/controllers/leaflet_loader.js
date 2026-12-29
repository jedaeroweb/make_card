// Leaflet을 CDN에서 한 번만 불러온다 (map_picker, map_view 컨트롤러 공용)
const LEAFLET_VERSION = "1.9.4"
let leafletPromise = null

export function loadLeaflet() {
    if (window.L) return Promise.resolve(window.L)
    if (leafletPromise) return leafletPromise

    leafletPromise = new Promise((resolve, reject) => {
        const css = document.createElement("link")
        css.rel = "stylesheet"
        css.href = `https://unpkg.com/leaflet@${LEAFLET_VERSION}/dist/leaflet.css`
        document.head.appendChild(css)

        const script = document.createElement("script")
        script.src = `https://unpkg.com/leaflet@${LEAFLET_VERSION}/dist/leaflet.js`
        script.onload = () => resolve(window.L)
        script.onerror = () => {
            leafletPromise = null
            script.remove()
            reject(new Error("leaflet load failed"))
        }
        document.head.appendChild(script)
    })
    return leafletPromise
}

export const TILE_URL = "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
export const TILE_OPTIONS = { maxZoom: 19, attribution: "&copy; OpenStreetMap contributors" }
