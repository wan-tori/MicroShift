;; title: MicroShift
;; version: 1.0.0
;; summary: Micromobility protocol tokenizing last-mile transportation trends
;; description: This contract manages e-scooter adoption tracking, shared mobility
;; infrastructure growth metrics, and rewards for participating in the micromobility ecosystem.

;; traits
;;

;; token definitions
(define-fungible-token microshift-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-station-inactive (err u106))
(define-constant err-invalid-ride (err u107))

;; Token economics
(define-constant token-decimals u6)
(define-constant ride-reward u1000000) ;; 1 token per ride
(define-constant station-setup-reward u5000000) ;; 5 tokens for setting up a station
(define-constant daily-station-reward u100000) ;; 0.1 token per day for active stations

;; data vars
(define-data-var total-rides uint u0)
(define-data-var total-stations uint u0)
(define-data-var total-distance-km uint u0)
(define-data-var protocol-paused bool false)

;; data maps

;; Station registry - tracks micromobility stations/hubs
(define-map stations
  { station-id: uint }
  {
    operator: principal,
    location-hash: (string-ascii 64), ;; Hash of GPS coordinates
    capacity: uint,
    active-vehicles: uint,
    is-active: bool,
    created-at: uint,
    last-reward-claim: uint
  }
)

;; Vehicle registry - tracks individual e-scooters/bikes
(define-map vehicles
  { vehicle-id: uint }
  {
    station-id: uint,
    vehicle-type: (string-ascii 20), ;; "e-scooter", "e-bike", etc.
    is-available: bool,
    total-rides: uint,
    total-distance-km: uint
  }
)

;; Ride history
(define-map rides
  { ride-id: uint }
  {
    rider: principal,
    vehicle-id: uint,
    start-station: uint,
    end-station: uint,
    distance-km: uint,
    duration-minutes: uint,
    timestamp: uint,
    tokens-earned: uint
  }
)

;; User statistics
(define-map user-stats
  { user: principal }
  {
    total-rides: uint,
    total-distance-km: uint,
    tokens-earned: uint,
    member-since: uint
  }
)

;; Station operators
(define-map station-operators
  { operator: principal }
  {
    stations-managed: uint,
    total-rides-facilitated: uint,
    tokens-earned: uint,
    registered-at: uint
  }
)

;; Counter for generating IDs
(define-data-var next-station-id uint u1)
(define-data-var next-vehicle-id uint u1)
(define-data-var next-ride-id uint u1)

;; public functions

;; Initialize user stats if not exists
(define-private (ensure-user-stats (user principal) (current-block uint))
  (match (map-get? user-stats { user: user })
    existing true
    (map-set user-stats
      { user: user }
      {
        total-rides: u0,
        total-distance-km: u0,
        tokens-earned: u0,
        member-since: current-block
      }
    )
  )
)

;; Register a new micromobility station
(define-public (register-station (location-hash (string-ascii 64)) (capacity uint))
  (let
    (
      (station-id (var-get next-station-id))
      (operator tx-sender)
    )
    (asserts! (not (var-get protocol-paused)) err-unauthorized)
    (asserts! (> capacity u0) err-invalid-amount)

    ;; Create station
    (map-set stations
      { station-id: station-id }
      {
        operator: operator,
        location-hash: location-hash,
        capacity: capacity,
        active-vehicles: u0,
        is-active: true,
        created-at: stacks-block-height,
        last-reward-claim: stacks-block-height
      }
    )

    ;; Initialize or update operator stats
    (match (map-get? station-operators { operator: operator })
      existing-operator
        (map-set station-operators
          { operator: operator }
          (merge existing-operator {
            stations-managed: (+ (get stations-managed existing-operator) u1)
          })
        )
      (map-set station-operators
        { operator: operator }
        {
          stations-managed: u1,
          total-rides-facilitated: u0,
          tokens-earned: u0,
          registered-at: stacks-block-height
        }
      )
    )

    ;; Increment counters
    (var-set next-station-id (+ station-id u1))
    (var-set total-stations (+ (var-get total-stations) u1))

    ;; Mint reward tokens for setting up infrastructure
    (try! (ft-mint? microshift-token station-setup-reward operator))

    (ok station-id)
  )
)

;; Register a vehicle at a station
(define-public (register-vehicle (station-id uint) (vehicle-type (string-ascii 20)))
  (let
    (
      (vehicle-id (var-get next-vehicle-id))
      (station (unwrap! (map-get? stations { station-id: station-id }) err-not-found))
    )
    (asserts! (not (var-get protocol-paused)) err-unauthorized)
    (asserts! (is-eq tx-sender (get operator station)) err-unauthorized)
    (asserts! (get is-active station) err-station-inactive)
    (asserts! (< (get active-vehicles station) (get capacity station)) err-invalid-amount)

    ;; Create vehicle
    (map-set vehicles
      { vehicle-id: vehicle-id }
      {
        station-id: station-id,
        vehicle-type: vehicle-type,
        is-available: true,
        total-rides: u0,
        total-distance-km: u0
      }
    )

    ;; Update station vehicle count
    (map-set stations
      { station-id: station-id }
      (merge station {
        active-vehicles: (+ (get active-vehicles station) u1)
      })
    )

    ;; Increment counter
    (var-set next-vehicle-id (+ vehicle-id u1))

    (ok vehicle-id)
  )
)

;; Record a completed ride
(define-public (record-ride
  (vehicle-id uint)
  (start-station uint)
  (end-station uint)
  (distance-km uint)
  (duration-minutes uint))
  (let
    (
      (ride-id (var-get next-ride-id))
      (rider tx-sender)
      (vehicle (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
      (start-stn (unwrap! (map-get? stations { station-id: start-station }) err-not-found))
      (end-stn (unwrap! (map-get? stations { station-id: end-station }) err-not-found))
      (tokens-to-mint ride-reward)
    )
    (asserts! (not (var-get protocol-paused)) err-unauthorized)
    (asserts! (> distance-km u0) err-invalid-ride)
    (asserts! (> duration-minutes u0) err-invalid-ride)
    (asserts! (get is-available vehicle) err-invalid-ride)
    (asserts! (get is-active start-stn) err-station-inactive)
    (asserts! (get is-active end-stn) err-station-inactive)

    ;; Ensure user stats exist
    (ensure-user-stats rider stacks-block-height)

    ;; Record the ride
    (map-set rides
      { ride-id: ride-id }
      {
        rider: rider,
        vehicle-id: vehicle-id,
        start-station: start-station,
        end-station: end-station,
        distance-km: distance-km,
        duration-minutes: duration-minutes,
        timestamp: stacks-block-height,
        tokens-earned: tokens-to-mint
      }
    )

    ;; Update vehicle stats
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle {
        total-rides: (+ (get total-rides vehicle) u1),
        total-distance-km: (+ (get total-distance-km vehicle) distance-km)
      })
    )

    ;; Update user stats
    (let
      ((user-data (unwrap-panic (map-get? user-stats { user: rider }))))
      (map-set user-stats
        { user: rider }
        {
          total-rides: (+ (get total-rides user-data) u1),
          total-distance-km: (+ (get total-distance-km user-data) distance-km),
          tokens-earned: (+ (get tokens-earned user-data) tokens-to-mint),
          member-since: (get member-since user-data)
        }
      )
    )

    ;; Update global stats
    (var-set total-rides (+ (var-get total-rides) u1))
    (var-set total-distance-km (+ (var-get total-distance-km) distance-km))
    (var-set next-ride-id (+ ride-id u1))

    ;; Mint reward tokens to rider
    (try! (ft-mint? microshift-token tokens-to-mint rider))

    (ok ride-id)
  )
)

;; Claim station operation rewards
(define-public (claim-station-rewards (station-id uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-not-found))
      (operator (get operator station))
      (blocks-elapsed (- stacks-block-height (get last-reward-claim station)))
      (reward-amount (* blocks-elapsed daily-station-reward))
    )
    (asserts! (is-eq tx-sender operator) err-unauthorized)
    (asserts! (get is-active station) err-station-inactive)
    (asserts! (> blocks-elapsed u0) err-invalid-amount)

    ;; Update last claim block
    (map-set stations
      { station-id: station-id }
      (merge station { last-reward-claim: stacks-block-height })
    )

    ;; Update operator stats
    (match (map-get? station-operators { operator: operator })
      existing-operator
        (map-set station-operators
          { operator: operator }
          (merge existing-operator {
            tokens-earned: (+ (get tokens-earned existing-operator) reward-amount)
          })
        )
      (map-set station-operators
        { operator: operator }
        {
          stations-managed: u0,
          total-rides-facilitated: u0,
          tokens-earned: reward-amount,
          registered-at: stacks-block-height
        }
      )
    )

    ;; Mint rewards
    (try! (ft-mint? microshift-token reward-amount operator))

    (ok reward-amount)
  )
)

;; Toggle station active status
(define-public (toggle-station-status (station-id uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get operator station)) err-unauthorized)

    (map-set stations
      { station-id: station-id }
      (merge station { is-active: (not (get is-active station)) })
    )

    (ok (not (get is-active station)))
  )
)

;; Transfer tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (is-eq tx-sender sender) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-transfer? microshift-token amount sender recipient))
    (match memo to-print (print to-print) 0x)
    (ok true)
  )
)

;; Admin function: pause protocol
(define-public (pause-protocol)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set protocol-paused true)
    (ok true)
  )
)

;; Admin function: unpause protocol
(define-public (unpause-protocol)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set protocol-paused false)
    (ok true)
  )
)

;; read only functions

;; Get token balance
(define-read-only (get-balance (account principal))
  (ok (ft-get-balance microshift-token account))
)

;; Get total supply
(define-read-only (get-total-supply)
  (ok (ft-get-supply microshift-token))
)

;; Get token name
(define-read-only (get-name)
  (ok "MicroShift Token")
)

;; Get token symbol
(define-read-only (get-symbol)
  (ok "MSHIFT")
)

;; Get token decimals
(define-read-only (get-decimals)
  (ok token-decimals)
)

;; Get token URI
(define-read-only (get-token-uri)
  (ok (some u"https://microshift.protocol/token-metadata.json"))
)

;; Get station details
(define-read-only (get-station (station-id uint))
  (ok (map-get? stations { station-id: station-id }))
)

;; Get vehicle details
(define-read-only (get-vehicle (vehicle-id uint))
  (ok (map-get? vehicles { vehicle-id: vehicle-id }))
)

;; Get ride details
(define-read-only (get-ride (ride-id uint))
  (ok (map-get? rides { ride-id: ride-id }))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Get station operator stats
(define-read-only (get-operator-stats (operator principal))
  (ok (map-get? station-operators { operator: operator }))
)

;; Get global protocol statistics
(define-read-only (get-protocol-stats)
  (ok {
    total-rides: (var-get total-rides),
    total-stations: (var-get total-stations),
    total-distance-km: (var-get total-distance-km),
    total-supply: (ft-get-supply microshift-token),
    is-paused: (var-get protocol-paused)
  })
)

;; Check if protocol is paused
(define-read-only (is-paused)
  (ok (var-get protocol-paused))
)

;; private functions
;;
