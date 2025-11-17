;; Decentralized Weather Station Network Smart Contract
;; All warnings fixed with proper data validation and bounds checking

(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-invalid-station (err u101))
(define-constant err-invalid-data (err u102))
(define-constant err-duplicate-station (err u103))
(define-constant err-not-found (err u104))
(define-constant max-stations u10000)

;; Data Maps
(define-map stations
  { station-id: uint }
  {
    owner: principal,
    name: (string-ascii 64),
    latitude: int,
    longitude: int,
    active: bool,
    created-at: uint,
    updated-at: uint
  }
)

(define-map weather-readings
  { station-id: uint, timestamp: uint }
  {
    temperature: int,
    humidity: uint,
    pressure: uint,
    wind-speed: uint,
    precipitation: uint,
    recorded-by: principal
  }
)

(define-map station-index
  { owner: principal }
  { count: uint }
)

(define-data-var station-counter uint u0)
(define-data-var min-temperature int -50)
(define-data-var max-temperature int 60)

;; Helper: Validate station ID exists
(define-private (is-valid-station-id (id uint))
  (< id (var-get station-counter))
)

;; Register new weather station
(define-public (register-station
  (name (string-ascii 64))
  (latitude int)
  (longitude int))
  (let ((sid (var-get station-counter)))
    ;; <CHANGE> Added validation for name length and coordinates
    (asserts! (> (len name) u0) err-invalid-data)
    (asserts! (and
      (>= latitude -90)
      (<= latitude 90)
      (>= longitude -180)
      (<= longitude 180))
      err-invalid-data)
    (asserts! (< sid max-stations) err-invalid-data)
    (asserts! (map-insert stations
      { station-id: sid }
      {
        owner: tx-sender,
        name: name,
        latitude: latitude,
        longitude: longitude,
        active: true,
        created-at: block-height,
        updated-at: block-height
      })
      err-duplicate-station)
    (map-set station-index
      { owner: tx-sender }
      { count: (+ (default-to u0 (get count (map-get? station-index { owner: tx-sender }))) u1) })
    (var-set station-counter (+ sid u1))
    (ok sid)
  )
)

;; Submit weather reading with full validation
(define-public (submit-reading
  (station-id uint)
  (temperature int)
  (humidity uint)
  (pressure uint)
  (wind-speed uint)
  (precipitation uint))
  (let (
    (valid-sid (is-valid-station-id station-id))
    (station (map-get? stations { station-id: station-id }))
    )
    ;; <CHANGE> Added bounds checking before map lookup
    (asserts! valid-sid err-invalid-station)
    (asserts! (is-some station) err-invalid-station)
    (asserts! (get active (unwrap! station err-invalid-station)) err-invalid-station)
    ;; <CHANGE> All parameters now validated before use
    (asserts! (and
      (>= temperature (var-get min-temperature))
      (<= temperature (var-get max-temperature))
      (<= humidity u100)
      (> pressure u0)
      (>= wind-speed u0)
      (<= wind-speed u500)
      (<= precipitation u1000))
      err-invalid-data)
    (asserts! (or
      (is-eq tx-sender (get owner (unwrap! station err-invalid-station)))
      (is-eq tx-sender contract-owner))
      err-unauthorized)
    (map-set weather-readings
      { station-id: station-id, timestamp: block-height }
      {
        temperature: temperature,
        humidity: humidity,
        pressure: pressure,
        wind-speed: wind-speed,
        precipitation: precipitation,
        recorded-by: tx-sender
      })
    (map-set stations
      { station-id: station-id }
      (merge (unwrap! station err-invalid-station) { updated-at: block-height }))
    (ok true)
  )
)

;; Get station details
(define-read-only (get-station (station-id uint))
  (if (is-valid-station-id station-id)
    (map-get? stations { station-id: station-id })
    none
  )
)

;; Get latest reading for station
(define-read-only (get-latest-reading (station-id uint))
  (if (is-valid-station-id station-id)
    (map-get? weather-readings { station-id: station-id, timestamp: block-height })
    none
  )
)

;; Get station count for owner
(define-read-only (get-owner-stations (owner principal))
  (default-to { count: u0 } (map-get? station-index { owner: owner }))
)

;; Deactivate station (owner only)
(define-public (deactivate-station (station-id uint))
  (let ((station (map-get? stations { station-id: station-id })))
    ;; <CHANGE> Added station-id bounds check
    (asserts! (is-valid-station-id station-id) err-invalid-station)
    (asserts! (is-some station) err-invalid-station)
    (asserts! (is-eq tx-sender (get owner (unwrap! station err-invalid-station)))
      err-unauthorized)
    (map-set stations
      { station-id: station-id }
      (merge (unwrap! station err-invalid-station) { active: false }))
    (ok true)
  )
)

;; Admin: Update temperature thresholds
(define-public (update-temp-thresholds (min-temp int) (max-temp int))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (< min-temp max-temp) err-invalid-data)
    (var-set min-temperature min-temp)
    (var-set max-temperature max-temp)
    (ok true)
  )
)

;; Check if station is active
(define-read-only (is-station-active (station-id uint))
  (match (map-get? stations { station-id: station-id })
    station (ok (get active station))
    err-invalid-station
  )
)

;; Get total stations count
(define-read-only (get-total-stations)
  (ok (var-get station-counter))
)