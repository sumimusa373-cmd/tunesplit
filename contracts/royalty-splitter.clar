;; TuneSplit - Blockchain Music Royalties Splitter
;; A decentralized system for transparent and automated distribution of music royalties

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-percentage (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-collaborator (err u107))
(define-constant err-track-not-active (err u108))
(define-constant err-no-collaborators (err u109))
(define-constant err-percentage-mismatch (err u110))

;; Data Variables
(define-data-var track-counter uint u0)
(define-data-var payment-counter uint u0)

;; Data Maps

;; Track information storage
(define-map tracks
  { track-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    artist: (string-ascii 100),
    release-date: uint,
    ipfs-hash: (string-ascii 64),
    total-earned: uint,
    is-active: bool,
    collaborator-count: uint,
    created-at: uint
  }
)

;; Collaborator splits for each track
(define-map collaborators
  { track-id: uint, collaborator: principal }
  {
    percentage: uint,
    total-earned: uint,
    last-withdrawal: uint
  }
)

;; Pending earnings for each collaborator per track
(define-map pending-earnings
  { track-id: uint, collaborator: principal }
  { amount: uint }
)

;; Payment history for audit trail
(define-map payment-history
  { payment-id: uint }
  {
    track-id: uint,
    amount: uint,
    timestamp: uint,
    distributor: principal
  }
)

;; Track metadata extended information
(define-map track-metadata
  { track-id: uint }
  {
    genre: (string-ascii 50),
    duration: uint,
    isrc-code: (string-ascii 20),
    total-payments: uint
  }
)

;; Collaborator list per track
(define-map track-collaborator-list
  { track-id: uint, index: uint }
  { collaborator: principal }
)

;; Read-only functions

(define-read-only (get-track (track-id uint))
  (map-get? tracks { track-id: track-id })
)

(define-read-only (get-collaborator-info (track-id uint) (collaborator principal))
  (map-get? collaborators { track-id: track-id, collaborator: collaborator })
)

(define-read-only (get-pending-earnings (track-id uint) (collaborator principal))
  (default-to 
    { amount: u0 }
    (map-get? pending-earnings { track-id: track-id, collaborator: collaborator })
  )
)

(define-read-only (get-payment-history (payment-id uint))
  (map-get? payment-history { payment-id: payment-id })
)

(define-read-only (get-track-metadata (track-id uint))
  (map-get? track-metadata { track-id: track-id })
)

(define-read-only (get-track-counter)
  (var-get track-counter)
)

(define-read-only (get-payment-counter)
  (var-get payment-counter)
)

(define-read-only (get-total-earned-by-collaborator (track-id uint) (collaborator principal))
  (match (map-get? collaborators { track-id: track-id, collaborator: collaborator })
    collab-info (ok (get total-earned collab-info))
    err-not-found
  )
)

(define-read-only (calculate-share (amount uint) (percentage uint))
  (ok (/ (* amount percentage) u10000))
)

(define-read-only (is-track-owner (track-id uint) (caller principal))
  (match (map-get? tracks { track-id: track-id })
    track-info (ok (is-eq caller (get owner track-info)))
    err-not-found
  )
)

;; Public functions

;; Register a new track with metadata
(define-public (register-track 
  (title (string-ascii 100))
  (artist (string-ascii 100))
  (release-date uint)
  (ipfs-hash (string-ascii 64))
  (genre (string-ascii 50))
  (duration uint)
  (isrc-code (string-ascii 20))
)
  (let
    (
      (new-track-id (+ (var-get track-counter) u1))
      (current-time stacks-block-height)
    )
    (asserts! (> (len title) u0) err-invalid-amount)
    (asserts! (> (len artist) u0) err-invalid-amount)
    
    (map-set tracks
      { track-id: new-track-id }
      {
        owner: tx-sender,
        title: title,
        artist: artist,
        release-date: release-date,
        ipfs-hash: ipfs-hash,
        total-earned: u0,
        is-active: true,
        collaborator-count: u0,
        created-at: current-time
      }
    )
    
    (map-set track-metadata
      { track-id: new-track-id }
      {
        genre: genre,
        duration: duration,
        isrc-code: isrc-code,
        total-payments: u0
      }
    )
    
    (var-set track-counter new-track-id)
    (ok new-track-id)
  )
)

;; Add a collaborator to a track with their percentage split
(define-public (add-collaborator (track-id uint) (collaborator principal) (percentage uint))
  (let
    (
      (track-info (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
      (current-collab-count (get collaborator-count track-info))
    )
    (asserts! (is-eq tx-sender (get owner track-info)) err-owner-only)
    (asserts! (get is-active track-info) err-track-not-active)
    (asserts! (and (> percentage u0) (<= percentage u10000)) err-invalid-percentage)
    (asserts! (is-none (map-get? collaborators { track-id: track-id, collaborator: collaborator })) err-already-exists)
    
    (map-set collaborators
      { track-id: track-id, collaborator: collaborator }
      {
        percentage: percentage,
        total-earned: u0,
        last-withdrawal: u0
      }
    )
    
    (map-set track-collaborator-list
      { track-id: track-id, index: current-collab-count }
      { collaborator: collaborator }
    )
    
    (map-set pending-earnings
      { track-id: track-id, collaborator: collaborator }
      { amount: u0 }
    )
    
    (map-set tracks
      { track-id: track-id }
      (merge track-info { collaborator-count: (+ current-collab-count u1) })
    )
    
    (ok true)
  )
)

;; Add payment to specific collaborator (used by distribute-royalties)
(define-public (add-collaborator-payment (track-id uint) (collaborator principal) (amount uint))
  (let
    (
      (track-info (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
      (collab-info (unwrap! (map-get? collaborators { track-id: track-id, collaborator: collaborator }) err-not-found))
      (share (/ (* amount (get percentage collab-info)) u10000))
      (current-pending (get amount (get-pending-earnings track-id collaborator)))
    )
    (asserts! (get is-active track-info) err-track-not-active)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Update pending earnings
    (map-set pending-earnings
      { track-id: track-id, collaborator: collaborator }
      { amount: (+ current-pending share) }
    )
    
    ;; Update collaborator total earned
    (map-set collaborators
      { track-id: track-id, collaborator: collaborator }
      (merge collab-info { total-earned: (+ (get total-earned collab-info) share) })
    )
    
    (ok share)
  )
)

;; Record royalty payment for a track
(define-public (record-payment (track-id uint) (amount uint))
  (let
    (
      (track-info (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
      (payment-id (+ (var-get payment-counter) u1))
    )
    (asserts! (get is-active track-info) err-track-not-active)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> (get collaborator-count track-info) u0) err-no-collaborators)
    
    ;; Record payment in history
    (map-set payment-history
      { payment-id: payment-id }
      {
        track-id: track-id,
        amount: amount,
        timestamp: stacks-block-height,
        distributor: tx-sender
      }
    )
    
    ;; Update track total earned
    (map-set tracks
      { track-id: track-id }
      (merge track-info { total-earned: (+ (get total-earned track-info) amount) })
    )
    
    ;; Update metadata payment count
    (match (map-get? track-metadata { track-id: track-id })
      metadata
        (map-set track-metadata
          { track-id: track-id }
          (merge metadata { total-payments: (+ (get total-payments metadata) u1) })
        )
      true
    )
    
    (var-set payment-counter payment-id)
    (ok payment-id)
  )
)

;; Withdraw pending earnings for a collaborator
(define-public (withdraw-earnings (track-id uint))
  (let
    (
      (collaborator tx-sender)
      (pending (get amount (get-pending-earnings track-id collaborator)))
      (collab-info (unwrap! (map-get? collaborators { track-id: track-id, collaborator: collaborator }) err-not-found))
    )
    (asserts! (> pending u0) err-insufficient-balance)
    
    ;; Reset pending earnings
    (map-set pending-earnings
      { track-id: track-id, collaborator: collaborator }
      { amount: u0 }
    )
    
    ;; Update last withdrawal timestamp
    (map-set collaborators
      { track-id: track-id, collaborator: collaborator }
      (merge collab-info { last-withdrawal: stacks-block-height })
    )
    
    ;; Transfer would happen here in production with stx-transfer
    (ok pending)
  )
)

;; Update collaborator percentage (only track owner)
(define-public (update-collaborator-percentage (track-id uint) (collaborator principal) (new-percentage uint))
  (let
    (
      (track-info (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
      (collab-info (unwrap! (map-get? collaborators { track-id: track-id, collaborator: collaborator }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner track-info)) err-owner-only)
    (asserts! (and (> new-percentage u0) (<= new-percentage u10000)) err-invalid-percentage)
    
    (map-set collaborators
      { track-id: track-id, collaborator: collaborator }
      (merge collab-info { percentage: new-percentage })
    )
    
    (ok true)
  )
)

;; Deactivate a track (only owner)
(define-public (deactivate-track (track-id uint))
  (let
    (
      (track-info (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner track-info)) err-owner-only)
    (asserts! (get is-active track-info) err-track-not-active)
    
    (map-set tracks
      { track-id: track-id }
      (merge track-info { is-active: false })
    )
    
    (ok true)
  )
)

;; Reactivate a track (only owner)
(define-public (reactivate-track (track-id uint))
  (let
    (
      (track-info (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner track-info)) err-owner-only)
    (asserts! (not (get is-active track-info)) err-track-not-active)
    
    (map-set tracks
      { track-id: track-id }
      (merge track-info { is-active: true })
    )
    
    (ok true)
  )
)

;; Get collaborator at specific index
(define-read-only (get-collaborator-at-index (track-id uint) (index uint))
  (map-get? track-collaborator-list { track-id: track-id, index: index })
)

;; title: royalty-splitter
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

