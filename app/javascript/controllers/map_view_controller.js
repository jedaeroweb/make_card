import { Controller } from "@hotwired/stimulus"
import { loadLeaflet, DEFAULT_CENTER, DEFAULT_ZOOM, TILE_URL, TILE_OPTIONS } from "controllers/leaflet_loader"

// 카드에 저장된 위·경도를 지도와 마커로 보여준다. 위·경도가 없으면 카드 주소로 찾고, 찾지 못하면 기본 위치를 마커 없이 보여준다
export default class extends Controller {
    static values = { latitude: Number, longitude: Number, searchUrl: String, zoom: { type: Number, default: 16 } }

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

            this.map = L.map(this.element, { scrollWheelZoom: false }).setView(point || DEFAULT_CENTER, point ? this.zoomValue : DEFAULT_ZOOM)
            L.tileLayer(TILE_URL, TILE_OPTIONS).addTo(this.map)
            if (point) L.marker(point).addTo(this.map)
        } catch (error) {
            // 지도 자체를 불러오지 못하면 빈칸을 남기지 않는다
            this.resizeObserver.disconnect()
            this.element.style.display = "none"
        } finally {
            this.initializing = false
        }
    }

    async findPoint() {
        if (this.hasLatitudeValue && this.hasLongitudeValue) return [this.latitudeValue, this.longitudeValue]
        if (!this.hasSearchUrlValue) return null

        try {
            const response = await fetch(this.searchUrlValue, { headers: { Accept: "application/json" } })
            const place = response.ok && (await response.json()).documents?.[0]
            return place ? [parseFloat(place.y), parseFloat(place.x)] : null
        } catch {
            return null
        }
    }
}
