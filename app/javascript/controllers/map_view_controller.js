import { Controller } from "@hotwired/stimulus"
import { loadLeaflet, TILE_URL, TILE_OPTIONS } from "controllers/leaflet_loader"

// 카드에 저장된 위·경도를 지도와 마커로 보여준다. 위·경도가 없으면 카드 주소로 찾는다
export default class extends Controller {
    static values = { latitude: Number, longitude: Number, searchUrl: String, failed: String, zoom: { type: Number, default: 16 } }

    connect() {
        this.resizeObserver = new ResizeObserver(() => {
            if (this.element.offsetWidth === 0) return
            if (this.map) {
                this.map.invalidateSize()
            } else {
                this.initMap()
            }
        })
        this.resizeObserver.observe(this.element)
    }

    disconnect() {
        this.resizeObserver?.disconnect()
        this.map?.remove()
        this.map = null
    }

    async initMap() {
        if (this.initializing) return
        this.initializing = true

        try {
            const [L, point] = await Promise.all([loadLeaflet(), this.findPoint()])
            if (this.map || !this.element.isConnected) return

            this.map = L.map(this.element, { scrollWheelZoom: false }).setView(point, this.zoomValue)
            L.tileLayer(TILE_URL, TILE_OPTIONS).addTo(this.map)
            L.marker(point).addTo(this.map)
        } catch (error) {
            this.showFailure()
        } finally {
            this.initializing = false
        }
    }

    // 미리보기에서는 이유를 알려주고, 실제 카드에서는 지도 칸을 숨긴다
    showFailure() {
        this.resizeObserver.disconnect()
        if (this.failedValue) {
            this.element.classList.add("map-empty")
            this.element.textContent = this.failedValue
        } else {
            this.element.style.display = "none"
        }
    }

    async findPoint() {
        if (this.hasLatitudeValue && this.hasLongitudeValue) return [this.latitudeValue, this.longitudeValue]

        const response = await fetch(this.searchUrlValue, { headers: { Accept: "application/json" } })
        const place = response.ok && (await response.json()).documents?.[0]
        if (!place) throw new Error("address not found")
        return [parseFloat(place.y), parseFloat(place.x)]
    }
}
