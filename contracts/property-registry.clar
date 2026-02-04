;; Property Registry - Blockchain Real Estate Verification System
;; Prevents property fraud through NFT-backed ownership verification

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPERTY-NOT-FOUND (err u101))
(define-constant ERR-PROPERTY-ALREADY-EXISTS (err u102))
(define-constant ERR-LISTING-NOT-FOUND (err u103))
(define-constant ERR-INVALID-PRICE (err u104))
(define-constant ERR-NOT-PROPERTY-OWNER (err u105))
(define-constant ERR-LISTING-NOT-ACTIVE (err u106))
(define-constant ERR-INSUFFICIENT-FUNDS (err u107))
(define-constant ERR-ALREADY-LISTED (err u108))
(define-constant ERR-REGISTRATIONS-PAUSED (err u109))
(define-constant ERR-INVALID-PROPERTY-DATA (err u110))
(define-constant ERR-TRANSFER-FAILED (err u111))
(define-constant ERR-PROPERTY-REVOKED (err u112))

;; Data Variables
(define-data-var property-id-nonce uint u0)
(define-data-var listing-id-nonce uint u0)
(define-data-var verification-fee uint u1000000)
(define-data-var registrations-paused bool false)
(define-data-var total-properties-registered uint u0)
(define-data-var total-listings-created uint u0)
(define-data-var total-sales-completed uint u0)

;; NFT Definition
(define-non-fungible-token property-nft uint)

;; Data Maps
(define-map properties
  { property-id: uint }
  {
    owner: principal,
    property-address: (string-ascii 256),
    square-footage: uint,
    property-type: (string-ascii 50),
    assessed-value: uint,
    registration-date: uint,
    verification-status: bool,
    revoked: bool,
    last-updated: uint
  }
)

(define-map listings
  { listing-id: uint }
  {
    property-id: uint,
    seller: principal,
    list-price: uint,
    listing-date: uint,
    status: (string-ascii 20),
    views: uint,
    last-price-update: uint
  }
)

(define-map property-to-listing
  { property-id: uint }
  { listing-id: uint }
)

(define-map ownership-history
  { property-id: uint, transfer-index: uint }
  {
    from-owner: principal,
    to-owner: principal,
    transfer-date: uint,
    sale-price: uint
  }
)

(define-map property-transfer-count
  { property-id: uint }
  { count: uint }
)

(define-map user-property-count
  { owner: principal }
  { count: uint }
)

;; Private Functions

(define-private (increment-property-nonce)
  (let ((current-id (var-get property-id-nonce)))
    (var-set property-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (increment-listing-nonce)
  (let ((current-id (var-get listing-id-nonce)))
    (var-set listing-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (get-transfer-count (property-id uint))
  (default-to u0 
    (get count (map-get? property-transfer-count { property-id: property-id }))
  )
)

(define-private (increment-transfer-count (property-id uint))
  (let ((current-count (get-transfer-count property-id)))
    (map-set property-transfer-count
      { property-id: property-id }
      { count: (+ current-count u1) }
    )
    (+ current-count u1)
  )
)

(define-private (get-user-property-count (owner principal))
  (default-to u0
    (get count (map-get? user-property-count { owner: owner }))
  )
)

(define-private (increment-user-property-count (owner principal))
  (let ((current-count (get-user-property-count owner)))
    (map-set user-property-count
      { owner: owner }
      { count: (+ current-count u1) }
    )
  )
)

(define-private (decrement-user-property-count (owner principal))
  (let ((current-count (get-user-property-count owner)))
    (if (> current-count u0)
      (map-set user-property-count
        { owner: owner }
        { count: (- current-count u1) }
      )
      true
    )
  )
)

(define-private (record-ownership-transfer (property-id uint) (from principal) (to principal) (price uint))
  (let ((transfer-index (increment-transfer-count property-id)))
    (map-set ownership-history
      { property-id: property-id, transfer-index: transfer-index }
      {
        from-owner: from,
        to-owner: to,
        transfer-date: stacks-block-height,
        sale-price: price
      }
    )
  )
)

;; Public Functions - Administrative

(define-public (update-verification-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set verification-fee new-fee)
    (ok true)
  )
)

(define-public (toggle-registrations)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set registrations-paused (not (var-get registrations-paused)))
    (ok (var-get registrations-paused))
  )
)

;; Public Functions - Property Management

(define-public (register-property 
  (property-address (string-ascii 256))
  (square-footage uint)
  (property-type (string-ascii 50))
  (assessed-value uint)
)
  (let
    (
      (new-property-id (increment-property-nonce))
    )
    (asserts! (not (var-get registrations-paused)) ERR-REGISTRATIONS-PAUSED)
    (asserts! (> square-footage u0) ERR-INVALID-PROPERTY-DATA)
    (asserts! (> assessed-value u0) ERR-INVALID-PROPERTY-DATA)
    
    (try! (stx-transfer? (var-get verification-fee) tx-sender CONTRACT-OWNER))
    (try! (nft-mint? property-nft new-property-id tx-sender))
    
    (map-set properties
      { property-id: new-property-id }
      {
        owner: tx-sender,
        property-address: property-address,
        square-footage: square-footage,
        property-type: property-type,
        assessed-value: assessed-value,
        registration-date: stacks-block-height,
        verification-status: true,
        revoked: false,
        last-updated: stacks-block-height
      }
    )
    
    (increment-user-property-count tx-sender)
    (var-set total-properties-registered (+ (var-get total-properties-registered) u1))
    
    (record-ownership-transfer new-property-id tx-sender tx-sender u0)
    
    (ok new-property-id)
  )
)

(define-public (update-property-metadata
  (property-id uint)
  (property-address (string-ascii 256))
  (square-footage uint)
  (assessed-value uint)
)
  (let
    (
      (property-data (unwrap! (map-get? properties { property-id: property-id }) ERR-PROPERTY-NOT-FOUND))
      (property-owner (unwrap! (nft-get-owner? property-nft property-id) ERR-PROPERTY-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender property-owner) ERR-NOT-PROPERTY-OWNER)
    (asserts! (not (get revoked property-data)) ERR-PROPERTY-REVOKED)
    (asserts! (> square-footage u0) ERR-INVALID-PROPERTY-DATA)
    (asserts! (> assessed-value u0) ERR-INVALID-PROPERTY-DATA)
    
    (map-set properties
      { property-id: property-id }
      (merge property-data {
        property-address: property-address,
        square-footage: square-footage,
        assessed-value: assessed-value,
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (transfer-property-ownership (property-id uint) (new-owner principal))
  (let
    (
      (property-data (unwrap! (map-get? properties { property-id: property-id }) ERR-PROPERTY-NOT-FOUND))
      (current-owner (unwrap! (nft-get-owner? property-nft property-id) ERR-PROPERTY-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-PROPERTY-OWNER)
    (asserts! (not (get revoked property-data)) ERR-PROPERTY-REVOKED)
    
    (try! (nft-transfer? property-nft property-id current-owner new-owner))
    
    (map-set properties
      { property-id: property-id }
      (merge property-data {
        owner: new-owner,
        last-updated: stacks-block-height
      })
    )
    
    (decrement-user-property-count current-owner)
    (increment-user-property-count new-owner)
    
    (record-ownership-transfer property-id current-owner new-owner u0)
    
    (ok true)
  )
)

(define-public (revoke-property (property-id uint))
  (let
    (
      (property-data (unwrap! (map-get? properties { property-id: property-id }) ERR-PROPERTY-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    (map-set properties
      { property-id: property-id }
      (merge property-data {
        revoked: true,
        verification-status: false,
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Public Functions - Listing Management

(define-public (create-listing (property-id uint) (list-price uint))
  (let
    (
      (property-data (unwrap! (map-get? properties { property-id: property-id }) ERR-PROPERTY-NOT-FOUND))
      (property-owner (unwrap! (nft-get-owner? property-nft property-id) ERR-PROPERTY-NOT-FOUND))
      (new-listing-id (increment-listing-nonce))
    )
    (asserts! (is-eq tx-sender property-owner) ERR-NOT-PROPERTY-OWNER)
    (asserts! (not (get revoked property-data)) ERR-PROPERTY-REVOKED)
    (asserts! (> list-price u0) ERR-INVALID-PRICE)
    (asserts! (is-none (map-get? property-to-listing { property-id: property-id })) ERR-ALREADY-LISTED)
    
    (map-set listings
      { listing-id: new-listing-id }
      {
        property-id: property-id,
        seller: tx-sender,
        list-price: list-price,
        listing-date: stacks-block-height,
        status: "active",
        views: u0,
        last-price-update: stacks-block-height
      }
    )
    
    (map-set property-to-listing
      { property-id: property-id }
      { listing-id: new-listing-id }
    )
    
    (var-set total-listings-created (+ (var-get total-listings-created) u1))
    
    (ok new-listing-id)
  )
)

(define-public (update-listing-price (listing-id uint) (new-price uint))
  (let
    (
      (listing-data (unwrap! (map-get? listings { listing-id: listing-id }) ERR-LISTING-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get seller listing-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status listing-data) "active") ERR-LISTING-NOT-ACTIVE)
    (asserts! (> new-price u0) ERR-INVALID-PRICE)
    
    (map-set listings
      { listing-id: listing-id }
      (merge listing-data {
        list-price: new-price,
        last-price-update: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (complete-sale (listing-id uint))
  (let
    (
      (listing-data (unwrap! (map-get? listings { listing-id: listing-id }) ERR-LISTING-NOT-FOUND))
      (property-id (get property-id listing-data))
      (property-data (unwrap! (map-get? properties { property-id: property-id }) ERR-PROPERTY-NOT-FOUND))
      (seller (get seller listing-data))
      (sale-price (get list-price listing-data))
    )
    (asserts! (is-eq (get status listing-data) "active") ERR-LISTING-NOT-ACTIVE)
    (asserts! (not (get revoked property-data)) ERR-PROPERTY-REVOKED)
    
    (try! (stx-transfer? sale-price tx-sender seller))
    (try! (nft-transfer? property-nft property-id seller tx-sender))
    
    (map-set properties
      { property-id: property-id }
      (merge property-data {
        owner: tx-sender,
        last-updated: stacks-block-height
      })
    )
    
    (map-set listings
      { listing-id: listing-id }
      (merge listing-data { status: "sold" })
    )
    
    (map-delete property-to-listing { property-id: property-id })
    
    (decrement-user-property-count seller)
    (increment-user-property-count tx-sender)
    
    (record-ownership-transfer property-id seller tx-sender sale-price)
    
    (var-set total-sales-completed (+ (var-get total-sales-completed) u1))
    
    (ok true)
  )
)

(define-public (cancel-listing (listing-id uint))
  (let
    (
      (listing-data (unwrap! (map-get? listings { listing-id: listing-id }) ERR-LISTING-NOT-FOUND))
      (property-id (get property-id listing-data))
    )
    (asserts! (is-eq tx-sender (get seller listing-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status listing-data) "active") ERR-LISTING-NOT-ACTIVE)
    
    (map-set listings
      { listing-id: listing-id }
      (merge listing-data { status: "cancelled" })
    )
    
    (map-delete property-to-listing { property-id: property-id })
    
    (ok true)
  )
)

(define-public (increment-listing-views (listing-id uint))
  (let
    (
      (listing-data (unwrap! (map-get? listings { listing-id: listing-id }) ERR-LISTING-NOT-FOUND))
    )
    (map-set listings
      { listing-id: listing-id }
      (merge listing-data { views: (+ (get views listing-data) u1) })
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-property-details (property-id uint))
  (ok (unwrap! (map-get? properties { property-id: property-id }) ERR-PROPERTY-NOT-FOUND))
)

(define-read-only (get-property-owner (property-id uint))
  (ok (unwrap! (nft-get-owner? property-nft property-id) ERR-PROPERTY-NOT-FOUND))
)

(define-read-only (get-listing-info (listing-id uint))
  (ok (unwrap! (map-get? listings { listing-id: listing-id }) ERR-LISTING-NOT-FOUND))
)

(define-read-only (get-property-listing (property-id uint))
  (match (map-get? property-to-listing { property-id: property-id })
    listing-mapping (ok (get listing-id listing-mapping))
    ERR-LISTING-NOT-FOUND
  )
)

(define-read-only (get-ownership-history (property-id uint) (transfer-index uint))
  (ok (map-get? ownership-history { property-id: property-id, transfer-index: transfer-index }))
)

(define-read-only (get-property-transfer-count (property-id uint))
  (ok (get-transfer-count property-id))
)

(define-read-only (get-user-properties-count (owner principal))
  (ok (get-user-property-count owner))
)

(define-read-only (verify-property-authenticity (property-id uint))
  (match (map-get? properties { property-id: property-id })
    property-data (ok {
      exists: true,
      verified: (get verification-status property-data),
      revoked: (get revoked property-data),
      owner: (get owner property-data)
    })
    (ok { exists: false, verified: false, revoked: false, owner: CONTRACT-OWNER })
  )
)

(define-read-only (get-verification-fee)
  (ok (var-get verification-fee))
)

(define-read-only (get-registrations-status)
  (ok (var-get registrations-paused))
)

(define-read-only (get-contract-stats)
  (ok {
    total-properties: (var-get total-properties-registered),
    total-listings: (var-get total-listings-created),
    total-sales: (var-get total-sales-completed),
    next-property-id: (var-get property-id-nonce),
    next-listing-id: (var-get listing-id-nonce)
  })
)

(define-read-only (is-property-listed (property-id uint))
  (ok (is-some (map-get? property-to-listing { property-id: property-id })))
)

;; title: property-registry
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

