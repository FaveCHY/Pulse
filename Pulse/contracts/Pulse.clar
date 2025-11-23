;; Pulse - Bitcoin-Powered Protocol for Decentralized Consensus and Community Action
;; A smart contract for transparent governance with referendum tracking and participatory decision-making

;; Constants
(define-constant PULSE-STEWARD tx-sender)
(define-constant REFERENDUM-WINDOW u1008) ;; ~7 days in blocks
(define-constant MIN-MEMBER-BOND u1000000) ;; Minimum tokens to submit referendum
(define-constant ERR-PERMISSION-DENIED (err u100))
(define-constant ERR-REFERENDUM-NOT-FOUND (err u101))
(define-constant ERR-WINDOW-EXPIRED (err u102))
(define-constant ERR-MEMBER-ALREADY-CAST (err u103))
(define-constant ERR-INSUFFICIENT-MEMBER-BOND (err u104))
(define-constant ERR-INVALID-REFERENDUM-CATEGORY (err u105))

;; Data Maps
(define-map community-referendums
  { referendum-number: uint }
  {
    sponsor: principal,
    referendum-subject: (string-ascii 256),
    referendum-description: (string-ascii 1024),
    affirmative-votes: uint,
    dissenting-votes: uint,
    introduced-block: uint,
    closing-block: uint,
    referendum-state: (string-ascii 16),
    referendum-category: (string-ascii 32),
    additional-metadata: (optional (buff 256))
  }
)

(define-map member-positions
  { referendum-number: uint, member: principal }
  { position-type: (string-ascii 8), position-strength: uint }
)

(define-map member-bonds
  { member: principal }
  { bond-total: uint, bond-timestamp: uint }
)

(define-map community-vault
  { vault-account: principal }
  { vault-amount: uint }
)

;; Data Variables
(define-data-var referendum-index uint u0)
(define-data-var total-bonded uint u0)

;; Get next referendum number
(define-private (get-next-referendum-number)
  (let ((index (var-get referendum-index)))
    (var-set referendum-index (+ index u1))
    index
  )
)

;; Submit a new community referendum
(define-public (submit-community-referendum (subject (string-ascii 256)) (description (string-ascii 1024)) (category (string-ascii 32)))
  (let (
    (sponsor-bond (default-to u0 (get bond-total (map-get? member-bonds { member: tx-sender }))))
    (ref-num (get-next-referendum-number))
    (closing (+ burn-block-height REFERENDUM-WINDOW))
  )
    (asserts! (>= sponsor-bond MIN-MEMBER-BOND) ERR-INSUFFICIENT-MEMBER-BOND)
    (asserts! (or (is-eq category "community-grant") (is-eq category "development-fund") (is-eq category "ecosystem-support")) ERR-INVALID-REFERENDUM-CATEGORY)
    (map-insert community-referendums
      { referendum-number: ref-num }
      {
        sponsor: tx-sender,
        referendum-subject: subject,
        referendum-description: description,
        affirmative-votes: u0,
        dissenting-votes: u0,
        introduced-block: burn-block-height,
        closing-block: closing,
        referendum-state: "open",
        referendum-category: category,
        additional-metadata: none
      }
    )
    (ok ref-num)
  )
)

;; Register member bond
(define-public (register-member-bond (amount uint))
  (let ((current-bond (default-to u0 (get bond-total (map-get? member-bonds { member: tx-sender })))))
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set member-bonds
      { member: tx-sender }
      { bond-total: (+ current-bond amount), bond-timestamp: burn-block-height }
    )
    (var-set total-bonded (+ (var-get total-bonded) amount))
    (ok true)
  )
)

;; Cast position on a community referendum
(define-public (cast-position (referendum-number uint) (position-type (string-ascii 8)))
  (let (
    (referendum (unwrap! (map-get? community-referendums { referendum-number: referendum-number }) ERR-REFERENDUM-NOT-FOUND))
    (member-bond (default-to u0 (get bond-total (map-get? member-bonds { member: tx-sender }))))
    (existing-position (map-get? member-positions { referendum-number: referendum-number, member: tx-sender }))
  )
    (asserts! (is-eq (get referendum-state referendum) "open") ERR-WINDOW-EXPIRED)
    (asserts! (< burn-block-height (get closing-block referendum)) ERR-WINDOW-EXPIRED)
    (asserts! (is-none existing-position) ERR-MEMBER-ALREADY-CAST)
    (asserts! (> member-bond u0) ERR-INSUFFICIENT-MEMBER-BOND)
    (asserts! (or (is-eq position-type "endorse") (is-eq position-type "reject")) ERR-REFERENDUM-NOT-FOUND)
    
    (if (is-eq position-type "endorse")
      (map-set community-referendums
        { referendum-number: referendum-number }
        (merge referendum { affirmative-votes: (+ (get affirmative-votes referendum) member-bond) })
      )
      (map-set community-referendums
        { referendum-number: referendum-number }
        (merge referendum { dissenting-votes: (+ (get dissenting-votes referendum) member-bond) })
      )
    )
    
    (map-insert member-positions
      { referendum-number: referendum-number, member: tx-sender }
      { position-type: position-type, position-strength: member-bond }
    )
    (ok true)
  )
)

;; Finalize community referendum window
(define-public (finalize-referendum-window (referendum-number uint))
  (let ((referendum (unwrap! (map-get? community-referendums { referendum-number: referendum-number }) ERR-REFERENDUM-NOT-FOUND)))
    (asserts! (>= burn-block-height (get closing-block referendum)) ERR-WINDOW-EXPIRED)
    (asserts! (is-eq (get referendum-state referendum) "open") ERR-REFERENDUM-NOT-FOUND)
    
    (if (> (get affirmative-votes referendum) (get dissenting-votes referendum))
      (map-set community-referendums
        { referendum-number: referendum-number }
        (merge referendum { referendum-state: "approved" })
      )
      (map-set community-referendums
        { referendum-number: referendum-number }
        (merge referendum { referendum-state: "rejected" })
      )
    )
    (ok true)
  )
)

;; Withdraw member bond
(define-public (withdraw-member-bond (amount uint))
  (let ((bond-record (unwrap! (map-get? member-bonds { member: tx-sender }) ERR-INSUFFICIENT-MEMBER-BOND)))
    (asserts! (>= (get bond-total bond-record) amount) ERR-INSUFFICIENT-MEMBER-BOND)
    (try! (as-contract (stx-transfer? amount tx-sender (as-contract tx-sender))))
    (map-set member-bonds
      { member: tx-sender }
      { bond-total: (- (get bond-total bond-record) amount), bond-timestamp: (get bond-timestamp bond-record) }
    )
    (var-set total-bonded (- (var-get total-bonded) amount))
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-referendum-data (referendum-number uint))
  (map-get? community-referendums { referendum-number: referendum-number })
)

(define-read-only (get-member-position (referendum-number uint) (member principal))
  (map-get? member-positions { referendum-number: referendum-number, member: member })
)

(define-read-only (get-member-bond (member principal))
  (map-get? member-bonds { member: member })
)

(define-read-only (get-total-bonded)
  (var-get total-bonded)
)

(define-read-only (get-total-referendums)
  (var-get referendum-index)
)