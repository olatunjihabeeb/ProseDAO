;; title: ProseDAO
;; version: 1.0.0
;; summary: Dynamic literature voting platform for creative prose development
;; description: Enables reader participation in narrative determinations and chapter
;;              prioritization through token-weighted voting

;; traits
;;

;; token definitions
;; Define the governance token for voting power
(define-fungible-token prose-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-chapter (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-voting-closed (err u106))

;; Initial token supply: 1 million tokens with 6 decimals
(define-constant initial-supply u1000000000000)

;; data vars
(define-data-var chapter-nonce uint u0)
(define-data-var proposal-nonce uint u0)

;; data maps

;; Store chapter information
(define-map chapters
  uint
  {
    author: principal,
    title: (string-ascii 100),
    content-hash: (string-ascii 64), ;; IPFS hash or similar
    votes: uint,
    created-at: uint,
    status: (string-ascii 20) ;; "active", "approved", "rejected"
  }
)

;; Store narrative proposals/directions
(define-map proposals
  uint
  {
    proposer: principal,
    description: (string-ascii 500),
    related-chapter: uint,
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    voting-ends: uint,
    executed: bool
  }
)

;; Track user votes on chapters
(define-map chapter-votes
  {chapter-id: uint, voter: principal}
  {weight: uint}
)

;; Track user votes on proposals
(define-map proposal-votes
  {proposal-id: uint, voter: principal}
  {vote: bool, weight: uint} ;; true = for, false = against
)

;; Track token balances for users (managed by fungible token)
;; Track user contribution scores
(define-map user-stats
  principal
  {
    chapters-submitted: uint,
    total-votes-cast: uint,
    reputation: uint
  }
)

;; public functions

;; Initialize the contract - mint initial supply to contract owner
(define-public (initialize)
  (begin
    (try! (ft-mint? prose-token initial-supply contract-owner))
    (ok true)
  )
)

;; Distribute tokens to users (only contract owner)
(define-public (distribute-tokens (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (ft-transfer? prose-token amount tx-sender recipient))
    (ok true)
  )
)

;; Submit a new chapter
(define-public (submit-chapter (title (string-ascii 100)) (content-hash (string-ascii 64)))
  (let
    (
      (chapter-id (+ (var-get chapter-nonce) u1))
      (current-height stacks-block-height)
    )
    (map-set chapters chapter-id
      {
        author: tx-sender,
        title: title,
        content-hash: content-hash,
        votes: u0,
        created-at: current-height,
        status: "active"
      }
    )
    (var-set chapter-nonce chapter-id)

    ;; Update user stats
    (match (map-get? user-stats tx-sender)
      stats (map-set user-stats tx-sender
              (merge stats {chapters-submitted: (+ (get chapters-submitted stats) u1)}))
      (map-set user-stats tx-sender {chapters-submitted: u1, total-votes-cast: u0, reputation: u0})
    )

    (ok chapter-id)
  )
)

;; Vote on a chapter with token-weighted voting
(define-public (vote-on-chapter (chapter-id uint) (vote-weight uint))
  (let
    (
      (chapter (unwrap! (map-get? chapters chapter-id) err-not-found))
      (voter-balance (ft-get-balance prose-token tx-sender))
    )
    ;; Check voter has sufficient balance
    (asserts! (>= voter-balance vote-weight) err-insufficient-balance)

    ;; Check if already voted
    (asserts! (is-none (map-get? chapter-votes {chapter-id: chapter-id, voter: tx-sender}))
              err-already-voted)

    ;; Record vote
    (map-set chapter-votes {chapter-id: chapter-id, voter: tx-sender}
      {weight: vote-weight}
    )

    ;; Update chapter votes
    (map-set chapters chapter-id
      (merge chapter {votes: (+ (get votes chapter) vote-weight)})
    )

    ;; Update voter stats
    (match (map-get? user-stats tx-sender)
      stats (map-set user-stats tx-sender
              (merge stats {
                total-votes-cast: (+ (get total-votes-cast stats) u1),
                reputation: (+ (get reputation stats) u1)
              }))
      (map-set user-stats tx-sender {
        chapters-submitted: u0,
        total-votes-cast: u1,
        reputation: u1
      })
    )

    (ok true)
  )
)

;; Create a narrative proposal
(define-public (create-proposal
                (description (string-ascii 500))
                (related-chapter uint)
                (voting-duration uint))
  (let
    (
      (proposal-id (+ (var-get proposal-nonce) u1))
      (current-height stacks-block-height)
    )
    ;; Verify chapter exists
    (asserts! (is-some (map-get? chapters related-chapter)) err-invalid-chapter)

    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        description: description,
        related-chapter: related-chapter,
        votes-for: u0,
        votes-against: u0,
        created-at: current-height,
        voting-ends: (+ current-height voting-duration),
        executed: false
      }
    )
    (var-set proposal-nonce proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a narrative proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool) (vote-weight uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (voter-balance (ft-get-balance prose-token tx-sender))
    )
    ;; Check voting is still open
    (asserts! (< stacks-block-height (get voting-ends proposal)) err-voting-closed)

    ;; Check voter has sufficient balance
    (asserts! (>= voter-balance vote-weight) err-insufficient-balance)

    ;; Check if already voted
    (asserts! (is-none (map-get? proposal-votes {proposal-id: proposal-id, voter: tx-sender}))
              err-already-voted)

    ;; Record vote
    (map-set proposal-votes {proposal-id: proposal-id, voter: tx-sender}
      {vote: vote-for, weight: vote-weight}
    )

    ;; Update proposal votes
    (if vote-for
      (map-set proposals proposal-id
        (merge proposal {votes-for: (+ (get votes-for proposal) vote-weight)}))
      (map-set proposals proposal-id
        (merge proposal {votes-against: (+ (get votes-against proposal) vote-weight)}))
    )

    (ok true)
  )
)

;; Update chapter status (e.g., approve/reject based on votes)
(define-public (update-chapter-status (chapter-id uint) (new-status (string-ascii 20)))
  (let
    (
      (chapter (unwrap! (map-get? chapters chapter-id) err-not-found))
    )
    ;; Only chapter author or contract owner can update status
    (asserts! (or (is-eq tx-sender (get author chapter))
                  (is-eq tx-sender contract-owner))
              err-unauthorized)

    (map-set chapters chapter-id
      (merge chapter {status: new-status})
    )
    (ok true)
  )
)

;; Execute proposal (mark as executed)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    ;; Check voting has ended
    (asserts! (>= stacks-block-height (get voting-ends proposal)) err-voting-closed)

    ;; Only proposer or contract owner can execute
    (asserts! (or (is-eq tx-sender (get proposer proposal))
                  (is-eq tx-sender contract-owner))
              err-unauthorized)

    ;; Check not already executed
    (asserts! (not (get executed proposal)) err-unauthorized)

    (map-set proposals proposal-id
      (merge proposal {executed: true})
    )
    (ok true)
  )
)

;; Transfer tokens between users
(define-public (transfer (amount uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-unauthorized)
    (try! (ft-transfer? prose-token amount sender recipient))
    (ok true)
  )
)

;; read only functions

;; Get chapter details
(define-read-only (get-chapter (chapter-id uint))
  (map-get? chapters chapter-id)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get user's vote on a chapter
(define-read-only (get-chapter-vote (chapter-id uint) (voter principal))
  (map-get? chapter-votes {chapter-id: chapter-id, voter: voter})
)

;; Get user's vote on a proposal
(define-read-only (get-proposal-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes {proposal-id: proposal-id, voter: voter})
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats user)
)

;; Get token balance
(define-read-only (get-balance (account principal))
  (ok (ft-get-balance prose-token account))
)

;; Get total token supply
(define-read-only (get-total-supply)
  (ok (ft-get-supply prose-token))
)

;; Get current chapter count
(define-read-only (get-chapter-count)
  (ok (var-get chapter-nonce))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
  (ok (var-get proposal-nonce))
)

;; Check if proposal voting is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (< stacks-block-height (get voting-ends proposal)))
    err-not-found
  )
)

;; Get proposal result (true if passed)
(define-read-only (get-proposal-result (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (> (get votes-for proposal) (get votes-against proposal)))
    err-not-found
  )
)

;; private functions
;;
