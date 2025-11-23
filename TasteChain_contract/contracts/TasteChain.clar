;; title: TasteChain
;; version: 1.0.0
;; summary: A supply chain protocol that tokenizes food product data and provenance
;; description: Secures authenticity and safety proofs on-chain for food products,
;;              enabling transparent tracking from origin to consumer

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-producer (err u105))

;; data vars
(define-data-var product-nonce uint u0)
(define-data-var provenance-nonce uint u0)

;; data maps

;; Product registry: stores core product information
(define-map products
  { product-id: uint }
  {
    name: (string-ascii 100),
    producer: principal,
    origin: (string-ascii 100),
    category: (string-ascii 50),
    created-at: uint,
    active: bool
  }
)

;; Provenance records: tracks the supply chain journey
(define-map provenance-records
  { record-id: uint }
  {
    product-id: uint,
    handler: principal,
    location: (string-ascii 100),
    timestamp: uint,
    action: (string-ascii 50),
    notes: (string-ascii 200)
  }
)

;; Product provenance index: links products to their provenance records
(define-map product-provenance-index
  { product-id: uint, index: uint }
  { record-id: uint }
)

;; Product provenance count: tracks number of records per product
(define-map product-provenance-count
  { product-id: uint }
  { count: uint }
)

;; Safety certifications: stores safety and quality proofs
(define-map safety-certifications
  { product-id: uint, cert-id: uint }
  {
    cert-type: (string-ascii 50),
    issuer: principal,
    issued-at: uint,
    expires-at: uint,
    cert-hash: (buff 32),
    verified: bool
  }
)

;; Safety certification count per product
(define-map product-cert-count
  { product-id: uint }
  { count: uint }
)

;; Authorized handlers: principals authorized to update supply chain data
(define-map authorized-handlers
  { handler: principal }
  { authorized: bool, authorized-at: uint }
)

;; Producer registry: tracks registered producers
(define-map producers
  { producer: principal }
  {
    name: (string-ascii 100),
    registered-at: uint,
    verified: bool
  }
)

;; public functions

;; Register a new producer
(define-public (register-producer (name (string-ascii 100)))
  (let
    (
      (producer tx-sender)
    )
    (asserts! (is-none (map-get? producers { producer: producer })) err-already-exists)
    (ok (map-set producers
      { producer: producer }
      {
        name: name,
        registered-at: stacks-block-height,
        verified: false
      }
    ))
  )
)

;; Verify a producer (owner only)
(define-public (verify-producer (producer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? producers { producer: producer })) err-not-found)
    (ok (map-set producers
      { producer: producer }
      (merge (unwrap-panic (map-get? producers { producer: producer }))
        { verified: true }
      )
    ))
  )
)

;; Register a new product
(define-public (register-product
  (name (string-ascii 100))
  (origin (string-ascii 100))
  (category (string-ascii 50))
)
  (let
    (
      (product-id (+ (var-get product-nonce) u1))
      (producer-data (map-get? producers { producer: tx-sender }))
    )
    ;; Verify producer is registered
    (asserts! (is-some producer-data) err-invalid-producer)

    (map-set products
      { product-id: product-id }
      {
        name: name,
        producer: tx-sender,
        origin: origin,
        category: category,
        created-at: stacks-block-height,
        active: true
      }
    )

    ;; Initialize provenance count
    (map-set product-provenance-count
      { product-id: product-id }
      { count: u0 }
    )

    ;; Initialize cert count
    (map-set product-cert-count
      { product-id: product-id }
      { count: u0 }
    )

    (var-set product-nonce product-id)
    (ok product-id)
  )
)

;; Add a provenance record
(define-public (add-provenance-record
  (product-id uint)
  (location (string-ascii 100))
  (action (string-ascii 50))
  (notes (string-ascii 200))
)
  (let
    (
      (record-id (+ (var-get provenance-nonce) u1))
      (product (map-get? products { product-id: product-id }))
      (current-count (default-to { count: u0 }
        (map-get? product-provenance-count { product-id: product-id })))
      (new-index (get count current-count))
    )
    ;; Verify product exists
    (asserts! (is-some product) err-not-found)

    ;; Verify handler is authorized or is the producer
    (asserts!
      (or
        (is-eq tx-sender (get producer (unwrap-panic product)))
        (default-to false (get authorized
          (map-get? authorized-handlers { handler: tx-sender })))
      )
      err-unauthorized
    )

    ;; Create provenance record
    (map-set provenance-records
      { record-id: record-id }
      {
        product-id: product-id,
        handler: tx-sender,
        location: location,
        timestamp: stacks-block-height,
        action: action,
        notes: notes
      }
    )

    ;; Update index
    (map-set product-provenance-index
      { product-id: product-id, index: new-index }
      { record-id: record-id }
    )

    ;; Update count
    (map-set product-provenance-count
      { product-id: product-id }
      { count: (+ new-index u1) }
    )

    (var-set provenance-nonce record-id)
    (ok record-id)
  )
)

;; Add safety certification
(define-public (add-safety-certification
  (product-id uint)
  (cert-type (string-ascii 50))
  (expires-at uint)
  (cert-hash (buff 32))
)
  (let
    (
      (product (map-get? products { product-id: product-id }))
      (current-count (default-to { count: u0 }
        (map-get? product-cert-count { product-id: product-id })))
      (cert-id (get count current-count))
    )
    ;; Verify product exists
    (asserts! (is-some product) err-not-found)

    ;; Verify caller is authorized or is the producer
    (asserts!
      (or
        (is-eq tx-sender (get producer (unwrap-panic product)))
        (default-to false (get authorized
          (map-get? authorized-handlers { handler: tx-sender })))
      )
      err-unauthorized
    )

    ;; Create certification
    (map-set safety-certifications
      { product-id: product-id, cert-id: cert-id }
      {
        cert-type: cert-type,
        issuer: tx-sender,
        issued-at: stacks-block-height,
        expires-at: expires-at,
        cert-hash: cert-hash,
        verified: false
      }
    )

    ;; Update count
    (map-set product-cert-count
      { product-id: product-id }
      { count: (+ cert-id u1) }
    )

    (ok cert-id)
  )
)

;; Verify a safety certification (owner only)
(define-public (verify-certification (product-id uint) (cert-id uint))
  (let
    (
      (cert (map-get? safety-certifications { product-id: product-id, cert-id: cert-id }))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some cert) err-not-found)

    (ok (map-set safety-certifications
      { product-id: product-id, cert-id: cert-id }
      (merge (unwrap-panic cert) { verified: true })
    ))
  )
)

;; Authorize a handler (owner only)
(define-public (authorize-handler (handler principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-handlers
      { handler: handler }
      {
        authorized: true,
        authorized-at: stacks-block-height
      }
    ))
  )
)

;; Revoke handler authorization (owner only)
(define-public (revoke-handler (handler principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-handlers
      { handler: handler }
      {
        authorized: false,
        authorized-at: stacks-block-height
      }
    ))
  )
)

;; Deactivate a product (producer only)
(define-public (deactivate-product (product-id uint))
  (let
    (
      (product (map-get? products { product-id: product-id }))
    )
    (asserts! (is-some product) err-not-found)
    (asserts! (is-eq tx-sender (get producer (unwrap-panic product))) err-unauthorized)

    (ok (map-set products
      { product-id: product-id }
      (merge (unwrap-panic product) { active: false })
    ))
  )
)

;; read only functions

;; Get product information
(define-read-only (get-product (product-id uint))
  (ok (map-get? products { product-id: product-id }))
)

;; Get provenance record
(define-read-only (get-provenance-record (record-id uint))
  (ok (map-get? provenance-records { record-id: record-id }))
)

;; Get provenance record by product and index
(define-read-only (get-product-provenance (product-id uint) (index uint))
  (match (map-get? product-provenance-index { product-id: product-id, index: index })
    index-data (get-provenance-record (get record-id index-data))
    (ok none)
  )
)

;; Get total provenance count for a product
(define-read-only (get-provenance-count (product-id uint))
  (ok (map-get? product-provenance-count { product-id: product-id }))
)

;; Get safety certification
(define-read-only (get-certification (product-id uint) (cert-id uint))
  (ok (map-get? safety-certifications { product-id: product-id, cert-id: cert-id }))
)

;; Get certification count for a product
(define-read-only (get-certification-count (product-id uint))
  (ok (map-get? product-cert-count { product-id: product-id }))
)

;; Check if handler is authorized
(define-read-only (is-authorized-handler (handler principal))
  (ok (default-to false
    (get authorized (map-get? authorized-handlers { handler: handler }))))
)

;; Get producer information
(define-read-only (get-producer (producer principal))
  (ok (map-get? producers { producer: producer }))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Get current product count
(define-read-only (get-product-count)
  (ok (var-get product-nonce))
)

;; Get current provenance record count
(define-read-only (get-total-provenance-count)
  (ok (var-get provenance-nonce))
)
