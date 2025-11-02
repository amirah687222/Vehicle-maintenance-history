;; Vehicle Maintenance History Tracker
;; A comprehensive smart contract for tracking vehicle service records, recalls, mileage verification,
;; ownership transfers, and condition reports

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-mileage (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-input (err u105))
(define-constant err-recall-resolved (err u106))
(define-constant err-vehicle-inactive (err u107))

;; Data Variables
(define-data-var service-record-nonce uint u0)
(define-data-var recall-nonce uint u0)
(define-data-var condition-report-nonce uint u0)

;; Data Maps

;; Vehicle registry with VIN as key
(define-map vehicles
  { vin: (string-ascii 17) }
  {
    owner: principal,
    current-mileage: uint,
    registered-at: uint,
    is-active: bool,
    last-service-block: uint
  }
)

;; Service records
(define-map service-records
  { record-id: uint }
  {
    vin: (string-ascii 17),
    service-type: (string-utf8 100),
    description: (string-utf8 500),
    mileage-at-service: uint,
    service-provider: principal,
    service-date: uint,
    cost: uint,
    has-warranty: bool,
    warranty-months: uint
  }
)

;; VIN to service record IDs mapping
(define-map vehicle-service-history
  { vin: (string-ascii 17), record-id: uint }
  { exists: bool }
)

;; Recall tracking
(define-map recalls
  { recall-id: uint }
  {
    vin: (string-ascii 17),
    recall-description: (string-utf8 500),
    issued-at: uint,
    severity: (string-ascii 20),
    is-resolved: bool,
    resolved-at: (optional uint),
    resolved-by: (optional principal)
  }
)

;; VIN to recall IDs mapping
(define-map vehicle-recalls
  { vin: (string-ascii 17), recall-id: uint }
  { exists: bool }
)

;; Condition reports
(define-map condition-reports
  { report-id: uint }
  {
    vin: (string-ascii 17),
    inspector: principal,
    inspection-date: uint,
    mileage: uint,
    overall-condition: (string-ascii 20),
    exterior-rating: uint,
    interior-rating: uint,
    mechanical-rating: uint,
    notes: (string-utf8 1000)
  }
)

;; Ownership history
(define-map ownership-history
  { vin: (string-ascii 17), transfer-count: uint }
  {
    previous-owner: principal,
    new-owner: principal,
    transfer-date: uint,
    transfer-mileage: uint
  }
)

;; Transfer count tracking
(define-map vehicle-transfer-count
  { vin: (string-ascii 17) }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-vehicle-info (vin (string-ascii 17)))
  (map-get? vehicles { vin: vin })
)

(define-read-only (get-service-record (record-id uint))
  (map-get? service-records { record-id: record-id })
)

(define-read-only (get-recall-info (recall-id uint))
  (map-get? recalls { recall-id: recall-id })
)

(define-read-only (get-condition-report (report-id uint))
  (map-get? condition-reports { report-id: report-id })
)

(define-read-only (get-service-record-count)
  (var-get service-record-nonce)
)

(define-read-only (get-recall-count)
  (var-get recall-nonce)
)

(define-read-only (get-transfer-count (vin (string-ascii 17)))
  (default-to 
    { count: u0 }
    (map-get? vehicle-transfer-count { vin: vin })
  )
)

(define-read-only (check-service-exists (vin (string-ascii 17)) (record-id uint))
  (default-to
    false
    (get exists (map-get? vehicle-service-history { vin: vin, record-id: record-id }))
  )
)

(define-read-only (check-recall-exists (vin (string-ascii 17)) (recall-id uint))
  (default-to
    false
    (get exists (map-get? vehicle-recalls { vin: vin, recall-id: recall-id }))
  )
)

;; Public functions

;; Register a new vehicle
(define-public (register-vehicle (vin (string-ascii 17)) (initial-mileage uint))
  (let
    (
      (existing-vehicle (map-get? vehicles { vin: vin }))
    )
    (asserts! (is-none existing-vehicle) err-already-exists)
    (asserts! (> (len vin) u0) err-invalid-input)
    (ok (map-set vehicles
      { vin: vin }
      {
        owner: tx-sender,
        current-mileage: initial-mileage,
        registered-at: block-height,
        is-active: true,
        last-service-block: block-height
      }
    ))
  )
)

;; Add a service record
(define-public (add-service-record 
  (vin (string-ascii 17))
  (service-type (string-utf8 100))
  (description (string-utf8 500))
  (mileage-at-service uint)
  (cost uint)
  (has-warranty bool)
  (warranty-months uint)
)
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
      (record-id (var-get service-record-nonce))
    )
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)
    (asserts! (get is-active vehicle) err-vehicle-inactive)
    (asserts! (>= mileage-at-service (get current-mileage vehicle)) err-invalid-mileage)
    (asserts! (> (len service-type) u0) err-invalid-input)
    
    ;; Update vehicle mileage
    (map-set vehicles
      { vin: vin }
      (merge vehicle { 
        current-mileage: mileage-at-service,
        last-service-block: block-height
      })
    )
    
    ;; Create service record
    (map-set service-records
      { record-id: record-id }
      {
        vin: vin,
        service-type: service-type,
        description: description,
        mileage-at-service: mileage-at-service,
        service-provider: tx-sender,
        service-date: block-height,
        cost: cost,
        has-warranty: has-warranty,
        warranty-months: warranty-months
      }
    )
    
    ;; Link service record to vehicle
    (map-set vehicle-service-history
      { vin: vin, record-id: record-id }
      { exists: true }
    )
    
    ;; Increment nonce
    (var-set service-record-nonce (+ record-id u1))
    (ok record-id)
  )
)

;; Record a recall
(define-public (record-recall
  (vin (string-ascii 17))
  (recall-description (string-utf8 500))
  (severity (string-ascii 20))
)
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
      (recall-id (var-get recall-nonce))
    )
    (asserts! (get is-active vehicle) err-vehicle-inactive)
    (asserts! (> (len recall-description) u0) err-invalid-input)
    
    ;; Create recall record
    (map-set recalls
      { recall-id: recall-id }
      {
        vin: vin,
        recall-description: recall-description,
        issued-at: block-height,
        severity: severity,
        is-resolved: false,
        resolved-at: none,
        resolved-by: none
      }
    )
    
    ;; Link recall to vehicle
    (map-set vehicle-recalls
      { vin: vin, recall-id: recall-id }
      { exists: true }
    )
    
    ;; Increment nonce
    (var-set recall-nonce (+ recall-id u1))
    (ok recall-id)
  )
)

;; Resolve a recall
(define-public (resolve-recall (recall-id uint))
  (let
    (
      (recall (unwrap! (map-get? recalls { recall-id: recall-id }) err-not-found))
      (vehicle (unwrap! (map-get? vehicles { vin: (get vin recall) }) err-not-found))
    )
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)
    (asserts! (not (get is-resolved recall)) err-recall-resolved)
    
    (ok (map-set recalls
      { recall-id: recall-id }
      (merge recall {
        is-resolved: true,
        resolved-at: (some block-height),
        resolved-by: (some tx-sender)
      })
    ))
  )
)

;; Update vehicle mileage
(define-public (update-mileage (vin (string-ascii 17)) (new-mileage uint))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
    )
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)
    (asserts! (get is-active vehicle) err-vehicle-inactive)
    (asserts! (>= new-mileage (get current-mileage vehicle)) err-invalid-mileage)
    
    (ok (map-set vehicles
      { vin: vin }
      (merge vehicle { current-mileage: new-mileage })
    ))
  )
)

;; Transfer ownership
(define-public (transfer-ownership (vin (string-ascii 17)) (new-owner principal))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
      (current-count (get count (get-transfer-count vin)))
    )
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)
    (asserts! (get is-active vehicle) err-vehicle-inactive)
    (asserts! (not (is-eq new-owner tx-sender)) err-invalid-input)
    
    ;; Record ownership history
    (map-set ownership-history
      { vin: vin, transfer-count: current-count }
      {
        previous-owner: tx-sender,
        new-owner: new-owner,
        transfer-date: block-height,
        transfer-mileage: (get current-mileage vehicle)
      }
    )
    
    ;; Update transfer count
    (map-set vehicle-transfer-count
      { vin: vin }
      { count: (+ current-count u1) }
    )
    
    ;; Transfer ownership
    (ok (map-set vehicles
      { vin: vin }
      (merge vehicle { owner: new-owner })
    ))
  )
)

;; Create condition report
(define-public (create-condition-report
  (vin (string-ascii 17))
  (overall-condition (string-ascii 20))
  (exterior-rating uint)
  (interior-rating uint)
  (mechanical-rating uint)
  (notes (string-utf8 1000))
)
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
      (report-id (var-get condition-report-nonce))
    )
    (asserts! (get is-active vehicle) err-vehicle-inactive)
    (asserts! (<= exterior-rating u10) err-invalid-input)
    (asserts! (<= interior-rating u10) err-invalid-input)
    (asserts! (<= mechanical-rating u10) err-invalid-input)
    
    (map-set condition-reports
      { report-id: report-id }
      {
        vin: vin,
        inspector: tx-sender,
        inspection-date: block-height,
        mileage: (get current-mileage vehicle),
        overall-condition: overall-condition,
        exterior-rating: exterior-rating,
        interior-rating: interior-rating,
        mechanical-rating: mechanical-rating,
        notes: notes
      }
    )
    
    (var-set condition-report-nonce (+ report-id u1))
    (ok report-id)
  )
)

;; Deactivate vehicle (for total loss, export, etc.)
(define-public (deactivate-vehicle (vin (string-ascii 17)))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
    )
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)
    (asserts! (get is-active vehicle) err-vehicle-inactive)
    
    (ok (map-set vehicles
      { vin: vin }
      (merge vehicle { is-active: false })
    ))
  )
)


;; title: maintenance-tracker
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

