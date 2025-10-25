;; Envelope Budgeting System - Clarity Smart Contract
;; Robust implementation with full budget management features

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-INVALID-AMOUNT (err u400))
(define-constant ERR-INSUFFICIENT-FUNDS (err u402))
(define-constant ERR-ENVELOPE-EXISTS (err u403))
(define-constant ERR-ENVELOPE-NOT-FOUND (err u404))
(define-constant ERR-ZERO-AMOUNT (err u405))
(define-constant ERR-INVALID-NAME (err u406))
(define-constant ERR-ZERO-BUDGET (err u407))

;; Data Structures
(define-map envelopes
  { user: principal, name: (string-ascii 32) }
  { budget: uint, spent: uint, created-at: uint }
)

(define-map envelope-history
  { user: principal, name: (string-ascii 32), tx-id: uint }
  { amount: uint, tx-type: (string-ascii 10), timestamp: uint }
)

(define-data-var tx-counter uint u0)

;; Private Functions

;; Validate envelope name
(define-private (is-valid-name (name (string-ascii 32)))
  (and
    (> (len name) u0)
    (<= (len name) u32)
  )
)

;; Get envelope key
(define-private (get-envelope-key (user principal) (name (string-ascii 32)))
  { user: user, name: name }
)

;; Record transaction
(define-private (record-tx (user principal) (name (string-ascii 32)) (amount uint) (tx-type (string-ascii 10)))
  (let ((tx-id (var-get tx-counter)))
    (map-set envelope-history
      { user: user, name: name, tx-id: tx-id }
      { amount: amount, tx-type: tx-type, timestamp: block-height }
    )
    (var-set tx-counter (+ tx-id u1))
    tx-id
  )
)

;; Public Functions

;; Create a new envelope
(define-public (create-envelope (name (string-ascii 32)) (initial-budget uint))
  (begin
    (asserts! (is-valid-name name) ERR-INVALID-NAME)
    (asserts! (> initial-budget u0) ERR-ZERO-AMOUNT)
    (asserts! (is-none (map-get? envelopes (get-envelope-key tx-sender name))) ERR-ENVELOPE-EXISTS)
    
    (map-set envelopes
      (get-envelope-key tx-sender name)
      { budget: initial-budget, spent: u0, created-at: block-height }
    )
    (record-tx tx-sender name initial-budget "CREATE")
    (ok true)
  )
)

;; Add funds to envelope
(define-public (add-funds (name (string-ascii 32)) (amount uint))
  (let ((envelope (map-get? envelopes (get-envelope-key tx-sender name))))
    (begin
      (asserts! (is-some envelope) ERR-ENVELOPE-NOT-FOUND)
      (asserts! (> amount u0) ERR-ZERO-AMOUNT)
      
      (let ((current (unwrap-panic envelope)))
        (map-set envelopes
          (get-envelope-key tx-sender name)
          {
            budget: (+ (get budget current) amount),
            spent: (get spent current),
            created-at: (get created-at current)
          }
        )
        (record-tx tx-sender name amount "ADD")
        (ok true)
      )
    )
  )
)

;; Spend from envelope
(define-public (spend-from-envelope (name (string-ascii 32)) (amount uint))
  (let ((envelope (map-get? envelopes (get-envelope-key tx-sender name))))
    (begin
      (asserts! (is-some envelope) ERR-ENVELOPE-NOT-FOUND)
      (asserts! (> amount u0) ERR-ZERO-AMOUNT)
      
      (let ((current (unwrap-panic envelope)))
        (let ((available (- (get budget current) (get spent current))))
          (begin
            (asserts! (>= available amount) ERR-INSUFFICIENT-FUNDS)
            (map-set envelopes
              (get-envelope-key tx-sender name)
              {
                budget: (get budget current),
                spent: (+ (get spent current) amount),
                created-at: (get created-at current)
              }
            )
            (record-tx tx-sender name amount "SPEND")
            (ok true)
          )
        )
      )
    )
  )
)

;; Reset envelope (admin only)
(define-public (reset-envelope (user principal) (name (string-ascii 32)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? envelopes (get-envelope-key user name))) ERR-ENVELOPE-NOT-FOUND)
    
    (let ((current (unwrap-panic (map-get? envelopes (get-envelope-key user name)))))
      (map-set envelopes
        (get-envelope-key user name)
        {
          budget: (get budget current),
          spent: u0,
          created-at: block-height
        }
      )
      (record-tx user name u0 "RESET")
      (ok true)
    )
  )
)

;; Read-Only Functions

;; Get envelope details
(define-read-only (get-envelope (name (string-ascii 32)))
  (map-get? envelopes (get-envelope-key tx-sender name))
)

;; Fixed type mismatch - both match arms now return (response uint uint)
(define-read-only (get-available-balance (name (string-ascii 32)))
  (let ((envelope (map-get? envelopes (get-envelope-key tx-sender name))))
    (match envelope
      envelope-data (ok (- (get budget envelope-data) (get spent envelope-data)))
      (err u404)
    )
  )
)

;; Fixed type mismatch - both match arms now return (response uint uint)
(define-read-only (get-spending-percentage (name (string-ascii 32)))
  (let ((envelope (map-get? envelopes (get-envelope-key tx-sender name))))
    (match envelope
      envelope-data
        (if (> (get budget envelope-data) u0)
          (ok (/ (* (get spent envelope-data) u100) (get budget envelope-data)))
          (ok u0)
        )
      (err u404)
    )
  )
)

;; Check if envelope exists
(define-read-only (envelope-exists (name (string-ascii 32)))
  (is-some (map-get? envelopes (get-envelope-key tx-sender name)))
)
