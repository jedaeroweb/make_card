import { Controller } from "@hotwired/stimulus"
import { loadLeaflet, TILE_URL, TILE_OPTIONS } from "controllers/leaflet_loader"

// 위·경도 입력 도우미: 지도 클릭/마커 드래그, 카드 주소 검색, 현재 위치, "lat, lng" 붙여넣기
const DEFAULT_CENTER = [37.5665, 126.9780] // 서울시청

export default class extends Controller {
    static targets = ["latitude", "longitude", "map", "message"]
    static values = {
        searchUrl: String,
        notFound: String,
        geoFailed: String,
        mapFailed: String
    }

    connect() {
        // 접힌(d-none) 상태에서는 크기가 0이므로, 보이게 될 때 지도를 만든다
        this.resizeObserver = new ResizeObserver(() => {
            if (this.mapTarget.offsetWidth === 0) return
            if (this.map) {
                this.map.invalidateSize()
            } else {
                this.initMap()
            }
        })
        this.resizeObserver.observe(this.mapTarget)
    }

    disconnect() {
        this.resizeObserver?.disconnect()
        this.map?.remove()
        this.map = null
        this.marker = null
    }

    async initMap() {
        if (this.initializing) return
        this.initializing = true

        try {
            const L = await loadLeaflet()
            if (this.map || !this.element.isConnected) return

            const point = this.currentPoint()
            this.map = L.map(this.mapTarget).setView(point || DEFAULT_CENTER, point ? 16 : 12)
            L.tileLayer(TILE_URL, TILE_OPTIONS).addTo(this.map)

            this.map.on("click", (event) => this.setPoint(event.latlng.lat, event.latlng.lng, { pan: false }))
            if (point) this.placeMarker(point)
        } catch (error) {
            this.showMessage(this.mapFailedValue)
            this.mapTarget.classList.add("d-none")
        } finally {
            this.initializing = false
        }
    }

    // 입력 필드가 바뀌면 지도에 반영
    inputChanged() {
        const point = this.currentPoint()
        if (point) {
            this.placeMarker(point)
            this.map?.setView(point, Math.max(this.map.getZoom(), 15))
        }
    }

    // "37.5665, 126.9780" 같은 문자열을 붙여넣으면 두 칸에 나눠 넣는다
    paste(event) {
        const text = (event.clipboardData || window.clipboardData)?.getData("text") || ""
        const match = text.trim().match(/^\(?\s*(-?\d+(?:\.\d+)?)\s*[,\s]\s*(-?\d+(?:\.\d+)?)\s*\)?$/)
        if (!match) return

        event.preventDefault()
        this.setPoint(parseFloat(match[1]), parseFloat(match[2]))
    }

    async searchAddress(event) {
        event.preventDefault()
        if (!this.searchUrlValue) return

        const button = event.currentTarget
        button.disabled = true
        this.showMessage("")

        try {
            const response = await fetch(this.searchUrlValue, { headers: { Accept: "application/json" } })
            const data = await response.json()
            const doc = data.documents?.[0]
            if (!response.ok || !doc) throw new Error("not found")

            this.setPoint(parseFloat(doc.y), parseFloat(doc.x))
        } catch (error) {
            this.showMessage(this.notFoundValue)
        } finally {
            button.disabled = false
        }
    }

    currentLocation(event) {
        event.preventDefault()
        if (!navigator.geolocation) {
            this.showMessage(this.geoFailedValue)
            return
        }

        const button = event.currentTarget
        button.disabled = true
        this.showMessage("")

        navigator.geolocation.getCurrentPosition(
            (position) => {
                button.disabled = false
                this.setPoint(position.coords.latitude, position.coords.longitude)
            },
            () => {
                button.disabled = false
                this.showMessage(this.geoFailedValue)
            },
            { enableHighAccuracy: true, timeout: 10000 }
        )
    }

    clear(event) {
        event.preventDefault()
        this.latitudeTarget.value = ""
        this.longitudeTarget.value = ""
        if (this.marker) {
            this.marker.remove()
            this.marker = null
        }
    }

    setPoint(lat, lng, { pan = true } = {}) {
        if (!Number.isFinite(lat) || !Number.isFinite(lng)) return
        if (Math.abs(lat) > 90 || Math.abs(lng) > 180) return

        this.latitudeTarget.value = lat.toFixed(6)
        this.longitudeTarget.value = lng.toFixed(6)
        this.showMessage("")

        this.placeMarker([lat, lng])
        if (pan) this.map?.setView([lat, lng], Math.max(this.map.getZoom(), 16))
    }

    placeMarker(point) {
        if (!this.map) return

        if (this.marker) {
            this.marker.setLatLng(point)
            return
        }

        this.marker = window.L.marker(point, { draggable: true }).addTo(this.map)
        this.marker.on("dragend", () => {
            const { lat, lng } = this.marker.getLatLng()
            this.setPoint(lat, lng, { pan: false })
        })
    }

    currentPoint() {
        const lat = parseFloat(this.latitudeTarget.value)
        const lng = parseFloat(this.longitudeTarget.value)
        if (!Number.isFinite(lat) || !Number.isFinite(lng)) return null
        if (Math.abs(lat) > 90 || Math.abs(lng) > 180) return null
        return [lat, lng]
    }

    showMessage(text) {
        if (!this.hasMessageTarget) return
        this.messageTarget.textContent = text
        this.messageTarget.classList.toggle("d-none", !text)
    }
}
