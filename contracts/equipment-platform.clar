(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u101))
(define-constant ERR_EQUIPMENT_NOT_FOUND (err u102))
(define-constant ERR_INVALID_INSTALLATION (err u103))
(define-constant ERR_MAINTENANCE_NOT_DUE (err u104))

(define-data-var next-equipment-id uint u1)

(define-map equipment
  { equipment-id: uint }
  {
    owner: principal,
    equipment-type: (string-ascii 50),
    location: (string-ascii 100),
    installation-date: uint,
    last-maintenance: uint,
    maintenance-interval: uint,
    status: (string-ascii 30)
  }
)

(define-map maintenance-records
  { equipment-id: uint, record-id: uint }
  {
    maintenance-date: uint,
    technician: principal,
    work-performed: (string-ascii 200),
    cost: uint
  }
)

(define-data-var next-record-id uint u1)

(define-public (register-equipment (equipment-type (string-ascii 50)) (location (string-ascii 100)) (maintenance-interval uint))
  (let
    (
      (equipment-id (var-get next-equipment-id))
    )
    (map-set equipment
      { equipment-id: equipment-id }
      {
        owner: tx-sender,
        equipment-type: equipment-type,
        location: location,
        installation-date: burn-block-height,
        last-maintenance: burn-block-height,
        maintenance-interval: maintenance-interval,
        status: "active"
      }
    )
    (var-set next-equipment-id (+ equipment-id u1))
    (ok equipment-id)
  )
)

(define-public (schedule-maintenance (equipment-id uint))
  (let
    (
      (equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) ERR_EQUIPMENT_NOT_FOUND))
    )
    (asserts! (is-eq (get owner equipment-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (>= (- burn-block-height (get last-maintenance equipment-data)) (get maintenance-interval equipment-data)) ERR_MAINTENANCE_NOT_DUE)
    (map-set equipment
      { equipment-id: equipment-id }
      (merge equipment-data { status: "maintenance-scheduled" })
    )
    (ok true)
  )
)

(define-public (record-maintenance (equipment-id uint) (work-performed (string-ascii 200)) (cost uint))
  (let
    (
      (equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) ERR_EQUIPMENT_NOT_FOUND))
      (record-id (var-get next-record-id))
    )
    (asserts! (is-eq (get owner equipment-data) tx-sender) ERR_UNAUTHORIZED)
    (map-set maintenance-records
      { equipment-id: equipment-id, record-id: record-id }
      {
        maintenance-date: burn-block-height,
        technician: tx-sender,
        work-performed: work-performed,
        cost: cost
      }
    )
    (map-set equipment
      { equipment-id: equipment-id }
      (merge equipment-data { 
        last-maintenance: burn-block-height,
        status: "active"
      })
    )
    (var-set next-record-id (+ record-id u1))
    (ok record-id)
  )
)

(define-public (update-equipment-status (equipment-id uint) (new-status (string-ascii 30)))
  (let
    (
      (equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) ERR_EQUIPMENT_NOT_FOUND))
    )
    (asserts! (is-eq (get owner equipment-data) tx-sender) ERR_UNAUTHORIZED)
    (map-set equipment
      { equipment-id: equipment-id }
      (merge equipment-data { status: new-status })
    )
    (ok true)
  )
)

(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment { equipment-id: equipment-id })
)

(define-read-only (get-maintenance-record (equipment-id uint) (record-id uint))
  (map-get? maintenance-records { equipment-id: equipment-id, record-id: record-id })
)

(define-read-only (get-next-equipment-id)
  (var-get next-equipment-id)
)

