;; title: WorkGov
;; version: 1.0.0
;; summary: Workplace democracy protocol for union contract ratification and employment voting
;; description: Enables secure on-chain member verification, proposal creation, and batch vote aggregation for workplace governance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-proposal-expired (err u104))
(define-constant err-proposal-not-expired (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-invalid-vote (err u107))
(define-constant err-proposal-active (err u108))

;; Data Variables
(define-data-var next-proposal-id uint u0)
(define-data-var total-members uint u0)
(define-data-var quorum-percentage uint u51) ;; 51% default quorum

;; Data Maps

;; Member registry with verification status
(define-map members
  principal
  {
    verified: bool,
    joined-at: uint,
    voting-power: uint
  }
)

;; Proposal structure for contract ratification and employment decisions
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    proposal-type: (string-ascii 20), ;; "contract" or "employment"
    created-at: uint,
    voting-end: uint,
    yes-votes: uint,
    no-votes: uint,
    total-voters: uint,
    executed: bool,
    passed: bool
  }
)

;; Track individual votes
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote: bool, ;; true = yes, false = no
    voting-power: uint,
    voted-at: uint
  }
)

;; Batch vote tracking for efficient aggregation
(define-map batch-votes
  { proposal-id: uint, batch-id: uint }
  {
    yes-count: uint,
    no-count: uint,
    voter-count: uint,
    processed: bool
  }
)

;; Read-only functions

(define-read-only (get-member (member principal))
  (map-get? members member)
)

(define-read-only (is-member (account principal))
  (is-some (map-get? members account))
)

(define-read-only (is-verified-member (account principal))
  (match (map-get? members account)
    member-data (get verified member-data)
    false
  )
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-total-members)
  (var-get total-members)
)

(define-read-only (get-quorum-percentage)
  (var-get quorum-percentage)
)

(define-read-only (calculate-quorum-votes)
  (/ (* (var-get total-members) (var-get quorum-percentage)) u100)
)

(define-read-only (check-proposal-passed (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (let
        (
          (quorum-votes (calculate-quorum-votes))
          (yes-votes (get yes-votes proposal))
          (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
        )
        (and
          (>= total-votes quorum-votes)
          (> yes-votes (get no-votes proposal))
        )
      )
    false
  )
)

;; Public functions

;; Member management
(define-public (register-member (new-member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-member new-member)) err-already-member)
    (map-set members new-member {
      verified: false,
      joined-at: stacks-block-height,
      voting-power: u1
    })
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

(define-public (verify-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-member member) err-not-member)
    (match (map-get? members member)
      member-data
        (begin
          (map-set members member (merge member-data { verified: true }))
          (ok true)
        )
      err-not-member
    )
  )
)

(define-public (update-voting-power (member principal) (new-power uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-member member) err-not-member)
    (match (map-get? members member)
      member-data
        (begin
          (map-set members member (merge member-data { voting-power: new-power }))
          (ok true)
        )
      err-not-member
    )
  )
)

;; Proposal management
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-utf8 500))
  (proposal-type (string-ascii 20))
  (voting-duration uint)
)
  (let
    (
      (proposal-id (var-get next-proposal-id))
    )
    (asserts! (is-verified-member tx-sender) err-not-member)
    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      proposal-type: proposal-type,
      created-at: stacks-block-height,
      voting-end: (+ stacks-block-height voting-duration),
      yes-votes: u0,
      no-votes: u0,
      total-voters: u0,
      executed: false,
      passed: false
    })
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Voting
(define-public (cast-vote (proposal-id uint) (vote-yes bool))
  (let
    (
      (voter tx-sender)
      (member-data (unwrap! (map-get? members voter) err-not-member))
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (voting-power (get voting-power member-data))
    )
    (asserts! (get verified member-data) err-not-member)
    (asserts! (<= stacks-block-height (get voting-end proposal)) err-proposal-expired)
    (asserts! (not (has-voted proposal-id voter)) err-already-voted)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: voter }
      {
        vote: vote-yes,
        voting-power: voting-power,
        voted-at: stacks-block-height
      }
    )

    ;; Update proposal vote counts
    (map-set proposals proposal-id
      (merge proposal {
        yes-votes: (if vote-yes
          (+ (get yes-votes proposal) voting-power)
          (get yes-votes proposal)
        ),
        no-votes: (if vote-yes
          (get no-votes proposal)
          (+ (get no-votes proposal) voting-power)
        ),
        total-voters: (+ (get total-voters proposal) u1)
      })
    )
    (ok true)
  )
)

;; Batch vote aggregation for gas efficiency
(define-public (aggregate-batch-votes
  (proposal-id uint)
  (batch-id uint)
  (voters (list 50 principal))
)
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (aggregation (fold process-batch-vote voters
        {
          proposal-id: proposal-id,
          yes-count: u0,
          no-count: u0,
          voter-count: u0,
          valid: true
        }
      ))
    )
    (asserts! (get valid aggregation) err-invalid-vote)

    (map-set batch-votes
      { proposal-id: proposal-id, batch-id: batch-id }
      {
        yes-count: (get yes-count aggregation),
        no-count: (get no-count aggregation),
        voter-count: (get voter-count aggregation),
        processed: true
      }
    )
    (ok true)
  )
)

;; Finalize proposal after voting period
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    (asserts! (> stacks-block-height (get voting-end proposal)) err-proposal-not-expired)
    (asserts! (not (get executed proposal)) err-proposal-active)

    (let
      (
        (passed (check-proposal-passed proposal-id))
      )
      (map-set proposals proposal-id
        (merge proposal {
          executed: true,
          passed: passed
        })
      )
      (ok passed)
    )
  )
)

;; Administrative functions
(define-public (set-quorum-percentage (new-quorum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-quorum u100) err-invalid-vote)
    (var-set quorum-percentage new-quorum)
    (ok true)
  )
)

;; Private functions

(define-private (process-batch-vote
  (voter principal)
  (acc { proposal-id: uint, yes-count: uint, no-count: uint, voter-count: uint, valid: bool })
)
  (if (get valid acc)
    (match (map-get? votes { proposal-id: (get proposal-id acc), voter: voter })
      vote-data
        {
          proposal-id: (get proposal-id acc),
          yes-count: (if (get vote vote-data)
            (+ (get yes-count acc) (get voting-power vote-data))
            (get yes-count acc)
          ),
          no-count: (if (get vote vote-data)
            (get no-count acc)
            (+ (get no-count acc) (get voting-power vote-data))
          ),
          voter-count: (+ (get voter-count acc) u1),
          valid: true
        }
      acc
    )
    acc
  )
)
