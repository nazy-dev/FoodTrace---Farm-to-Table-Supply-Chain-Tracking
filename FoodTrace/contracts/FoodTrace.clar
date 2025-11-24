;; FoodTrace - Farm-to-Table Supply Chain Tracking
;; Food origin verification, quality tracking, and certification

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-expired (err u103))
(define-constant err-contaminated (err u104))
(define-constant err-invalid-quantity (err u105))

(define-data-var next-batch-id uint u1)
(define-data-var next-checkpoint-id uint u1)
(define-data-var next-recall-id uint u1)
(define-data-var total-batches uint u0)

(define-map food-batches
  uint
  {
    producer: principal,
    product-name: (string-ascii 128),
    category: (string-ascii 32),
    quantity: uint,
    unit: (string-ascii 16),
    production-date: uint,
    expiry-date: uint,
    origin-location: (string-ascii 128),
    current-holder: principal,
    status: (string-ascii 32),
    organic-certified: bool,
    created-at: uint
  }
)

(define-map supply-chain-checkpoints
  uint
  {
    batch-id: uint,
    handler: principal,
    location: (string-ascii 128),
    checkpoint-type: (string-ascii 32),
    temperature: (optional uint),
    humidity: (optional uint),
    notes: (string-ascii 256),
    timestamp: uint
  }
)

(define-map batch-checkpoints
  uint
  (list 30 uint)
)

(define-map quality-inspections
  {batch-id: uint, inspection-id: uint}
  {
    inspector: principal,
    passed: bool,
    test-results: (string-ascii 256),
    contaminants-found: bool,
    inspection-date: uint
  }
)

(define-map certifications
  {batch-id: uint, cert-type: (string-ascii 32)}
  {
    certifier: principal,
    issued-at: uint,
    valid-until: uint,
    certificate-hash: (string-ascii 64)
  }
)

(define-map producer-profiles
  principal
  {
    farm-name: (string-ascii 128),
    location: (string-ascii 128),
    certifications: (list 5 (string-ascii 32)),
    total-batches: uint,
    verified: bool
  }
)

(define-map recalls
  uint
  {
    batch-ids: (list 20 uint),
    reason: (string-ascii 256),
    severity: (string-ascii 16),
    issued-by: principal,
    issued-at: uint
  }
)

(define-public (register-producer
    (farm-name (string-ascii 128))
    (location (string-ascii 128))
    (cert-list (list 5 (string-ascii 32))))
  (begin
    (map-set producer-profiles tx-sender {
      farm-name: farm-name,
      location: location,
      certifications: cert-list,
      total-batches: u0,
      verified: false
    })

    (print {event: "producer-registered", producer: tx-sender})
    (ok true)
  )
)

(define-public (create-batch
    (product-name (string-ascii 128))
    (category (string-ascii 32))
    (quantity uint)
    (unit (string-ascii 16))
    (expiry-days uint)
    (origin (string-ascii 128))
    (organic bool))
  (let ((batch-id (var-get next-batch-id)))
    (asserts! (is-some (map-get? producer-profiles tx-sender)) err-not-found)
    (asserts! (> quantity u0) err-invalid-quantity)

    (map-set food-batches batch-id {
      producer: tx-sender,
      product-name: product-name,
      category: category,
      quantity: quantity,
      unit: unit,
      production-date: block-height,
      expiry-date: (+ block-height expiry-days),
      origin-location: origin,
      current-holder: tx-sender,
      status: "harvested",
      organic-certified: organic,
      created-at: block-height
    })

    (var-set next-batch-id (+ batch-id u1))
    (var-set total-batches (+ (var-get total-batches) u1))

    (let ((producer (unwrap! (map-get? producer-profiles tx-sender) err-not-found)))
      (map-set producer-profiles tx-sender
        (merge producer {total-batches: (+ (get total-batches producer) u1)}))
    )

    (print {event: "batch-created", batch-id: batch-id, product: product-name})
    (ok batch-id)
  )
)

(define-public (add-checkpoint
    (batch-id uint)
    (location (string-ascii 128))
    (checkpoint-type (string-ascii 32))
    (temperature (optional uint))
    (humidity (optional uint))
    (notes (string-ascii 256)))
  (let (
    (batch (unwrap! (map-get? food-batches batch-id) err-not-found))
    (checkpoint-id (var-get next-checkpoint-id))
    (existing-checkpoints (default-to (list) (map-get? batch-checkpoints batch-id)))
  )
    (map-set supply-chain-checkpoints checkpoint-id {
      batch-id: batch-id,
      handler: tx-sender,
      location: location,
      checkpoint-type: checkpoint-type,
      temperature: temperature,
      humidity: humidity,
      notes: notes,
      timestamp: block-height
    })

    (map-set batch-checkpoints batch-id
      (unwrap-panic (as-max-len? (append existing-checkpoints checkpoint-id) u30)))

    (var-set next-checkpoint-id (+ checkpoint-id u1))

    (print {event: "checkpoint-added", batch-id: batch-id, checkpoint-id: checkpoint-id})
    (ok checkpoint-id)
  )
)

(define-public (transfer-custody (batch-id uint) (new-holder principal))
  (let ((batch (unwrap! (map-get? food-batches batch-id) err-not-found)))
    (asserts! (is-eq tx-sender (get current-holder batch)) err-unauthorized)
    (asserts! (< block-height (get expiry-date batch)) err-expired)

    (map-set food-batches batch-id
      (merge batch {current-holder: new-holder}))

    (print {event: "custody-transferred", batch-id: batch-id, new-holder: new-holder})
    (ok true)
  )
)

(define-public (add-quality-inspection
    (batch-id uint)
    (inspection-id uint)
    (passed bool)
    (test-results (string-ascii 256))
    (contaminants bool))
  (let ((batch (unwrap! (map-get? food-batches batch-id) err-not-found)))
    (map-set quality-inspections {batch-id: batch-id, inspection-id: inspection-id} {
      inspector: tx-sender,
      passed: passed,
      test-results: test-results,
      contaminants-found: contaminants,
      inspection-date: block-height
    })

    (if contaminants
      (map-set food-batches batch-id
        (merge batch {status: "contaminated"}))
      true
    )

    (print {event: "inspection-added", batch-id: batch-id, passed: passed})
    (ok true)
  )
)

(define-public (add-certification
    (batch-id uint)
    (cert-type (string-ascii 32))
    (valid-days uint)
    (cert-hash (string-ascii 64)))
  (let ((batch (unwrap! (map-get? food-batches batch-id) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set certifications {batch-id: batch-id, cert-type: cert-type} {
      certifier: tx-sender,
      issued-at: block-height,
      valid-until: (+ block-height valid-days),
      certificate-hash: cert-hash
    })

    (print {event: "certification-added", batch-id: batch-id, type: cert-type})
    (ok true)
  )
)

(define-public (issue-recall
    (batch-ids (list 20 uint))
    (reason (string-ascii 256))
    (severity (string-ascii 16)))
  (let ((recall-id (var-get next-recall-id)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set recalls recall-id {
      batch-ids: batch-ids,
      reason: reason,
      severity: severity,
      issued-by: tx-sender,
      issued-at: block-height
    })

    (var-set next-recall-id (+ recall-id u1))

    (print {event: "recall-issued", recall-id: recall-id, severity: severity})
    (ok recall-id)
  )
)

(define-public (update-batch-status (batch-id uint) (new-status (string-ascii 32)))
  (let ((batch (unwrap! (map-get? food-batches batch-id) err-not-found)))
    (asserts! (is-eq tx-sender (get current-holder batch)) err-unauthorized)

    (map-set food-batches batch-id (merge batch {status: new-status}))

    (print {event: "status-updated", batch-id: batch-id, status: new-status})
    (ok true)
  )
)

(define-public (verify-producer (producer principal))
  (let ((profile (unwrap! (map-get? producer-profiles producer) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set producer-profiles producer (merge profile {verified: true}))

    (print {event: "producer-verified", producer: producer})
    (ok true)
  )
)

(define-read-only (get-batch (batch-id uint))
  (map-get? food-batches batch-id)
)

(define-read-only (get-checkpoint (checkpoint-id uint))
  (map-get? supply-chain-checkpoints checkpoint-id)
)

(define-read-only (get-batch-history (batch-id uint))
  (ok (default-to (list) (map-get? batch-checkpoints batch-id)))
)

(define-read-only (get-inspection (batch-id uint) (inspection-id uint))
  (map-get? quality-inspections {batch-id: batch-id, inspection-id: inspection-id})
)

(define-read-only (get-certification (batch-id uint) (cert-type (string-ascii 32)))
  (map-get? certifications {batch-id: batch-id, cert-type: cert-type})
)

(define-read-only (get-producer-profile (producer principal))
  (map-get? producer-profiles producer)
)

(define-read-only (get-recall (recall-id uint))
  (map-get? recalls recall-id)
)

(define-read-only (is-batch-expired (batch-id uint))
  (match (map-get? food-batches batch-id)
    batch (ok (> block-height (get expiry-date batch)))
    err-not-found
  )
)

(define-read-only (get-platform-stats)
  (ok {
    total-batches: (var-get total-batches)
  })
)
