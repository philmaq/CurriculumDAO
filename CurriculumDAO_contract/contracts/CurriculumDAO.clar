;; title: CurriculumDAO
;; version: 1.0.0
;; summary: Academic governance contract for curriculum voting and teaching methodology approval
;; description: Enables faculty participation in transparent educational policy decision-making
;;              through proposal creation, voting, and execution mechanisms

;; ========================================
;; Constants
;; ========================================

;; Contract owner (deployer)
(define-constant CONTRACT_OWNER tx-sender)

;; Error codes
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_NOT_FACULTY (err u101))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u102))
(define-constant ERR_ALREADY_VOTED (err u103))
(define-constant ERR_VOTING_CLOSED (err u104))
(define-constant ERR_VOTING_ACTIVE (err u105))
(define-constant ERR_INVALID_PROPOSAL_TYPE (err u106))
(define-constant ERR_INSUFFICIENT_QUORUM (err u107))
(define-constant ERR_ALREADY_EXECUTED (err u108))
(define-constant ERR_FACULTY_EXISTS (err u109))
(define-constant ERR_INVALID_DURATION (err u110))
(define-constant ERR_PROPOSAL_REJECTED (err u111))

;; Proposal types
(define-constant PROPOSAL_TYPE_CURRICULUM u1)
(define-constant PROPOSAL_TYPE_METHODOLOGY u2)
(define-constant PROPOSAL_TYPE_POLICY u3)

;; Voting parameters
(define-constant MIN_VOTING_PERIOD u144)  ;; ~24 hours in blocks (10 min/block)
(define-constant MAX_VOTING_PERIOD u4320) ;; ~30 days in blocks
(define-constant QUORUM_PERCENTAGE u51)   ;; 51% required for quorum

;; ========================================
;; Data Variables
;; ========================================

;; Counter for proposal IDs
(define-data-var proposal-counter uint u0)

;; Total number of registered faculty members
(define-data-var faculty-count uint u0)

;; ========================================
;; Data Maps
;; ========================================

;; Faculty member registry
(define-map faculty-members
    principal
    {
        name: (string-ascii 100),
        department: (string-ascii 50),
        registered-at: uint,
        is-active: bool
    }
)

;; Proposals storage
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: uint,
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        passed: bool
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, voted-at: uint }
)

;; ========================================
;; Private Functions
;; ========================================

;; Check if caller is a registered and active faculty member
(define-private (is-faculty-member (caller principal))
    (match (map-get? faculty-members caller)
        faculty (get is-active faculty)
        false
    )
)

;; Check if a proposal exists
(define-private (proposal-exists (proposal-id uint))
    (is-some (map-get? proposals proposal-id))
)

;; Check if voting period is active
(define-private (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (>= stacks-block-height (get start-block proposal))
            (<= stacks-block-height (get end-block proposal))
        )
        false
    )
)

;; Check if voting period has ended
(define-private (is-voting-ended (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (> stacks-block-height (get end-block proposal))
        false
    )
)

;; Check if user has already voted
(define-private (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Validate proposal type
(define-private (is-valid-proposal-type (proposal-type uint))
    (or
        (is-eq proposal-type PROPOSAL_TYPE_CURRICULUM)
        (or
            (is-eq proposal-type PROPOSAL_TYPE_METHODOLOGY)
            (is-eq proposal-type PROPOSAL_TYPE_POLICY)
        )
    )
)

;; Calculate if quorum is met
(define-private (quorum-met (votes-for uint) (votes-against uint))
    (let (
        (total-votes (+ votes-for votes-against))
        (current-faculty (var-get faculty-count))
    )
        (if (is-eq current-faculty u0)
            false
            (>= (* total-votes u100) (* current-faculty QUORUM_PERCENTAGE))
        )
    )
)

;; ========================================
;; Public Functions - Admin
;; ========================================

;; Register a new faculty member (only contract owner)
(define-public (register-faculty (faculty-address principal) (name (string-ascii 100)) (department (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (is-none (map-get? faculty-members faculty-address)) ERR_FACULTY_EXISTS)
        (map-set faculty-members faculty-address {
            name: name,
            department: department,
            registered-at: stacks-block-height,
            is-active: true
        })
        (var-set faculty-count (+ (var-get faculty-count) u1))
        (ok true)
    )
)

;; Deactivate a faculty member (only contract owner)
(define-public (deactivate-faculty (faculty-address principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (match (map-get? faculty-members faculty-address)
            faculty (begin
                (map-set faculty-members faculty-address (merge faculty { is-active: false }))
                (var-set faculty-count (- (var-get faculty-count) u1))
                (ok true)
            )
            ERR_NOT_FACULTY
        )
    )
)

;; Reactivate a faculty member (only contract owner)
(define-public (reactivate-faculty (faculty-address principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (match (map-get? faculty-members faculty-address)
            faculty (begin
                (asserts! (not (get is-active faculty)) ERR_FACULTY_EXISTS)
                (map-set faculty-members faculty-address (merge faculty { is-active: true }))
                (var-set faculty-count (+ (var-get faculty-count) u1))
                (ok true)
            )
            ERR_NOT_FACULTY
        )
    )
)

;; ========================================
;; Public Functions - Proposals
;; ========================================

;; Create a new proposal (faculty only)
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type uint)
    (voting-duration uint))
    (let (
        (proposal-id (+ (var-get proposal-counter) u1))
        (start-block stacks-block-height)
        (end-block (+ stacks-block-height voting-duration))
    )
        (asserts! (is-faculty-member tx-sender) ERR_NOT_FACULTY)
        (asserts! (is-valid-proposal-type proposal-type) ERR_INVALID_PROPOSAL_TYPE)
        (asserts! (and (>= voting-duration MIN_VOTING_PERIOD) (<= voting-duration MAX_VOTING_PERIOD)) ERR_INVALID_DURATION)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            proposal-type: proposal-type,
            start-block: start-block,
            end-block: end-block,
            votes-for: u0,
            votes-against: u0,
            executed: false,
            passed: false
        })
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal (faculty only)
(define-public (vote (proposal-id uint) (vote-for bool))
    (begin
        (asserts! (is-faculty-member tx-sender) ERR_NOT_FACULTY)
        (asserts! (proposal-exists proposal-id) ERR_PROPOSAL_NOT_FOUND)
        (asserts! (is-voting-active proposal-id) ERR_VOTING_CLOSED)
        (asserts! (not (has-voted proposal-id tx-sender)) ERR_ALREADY_VOTED)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-for, voted-at: stacks-block-height }
        )

        ;; Update proposal vote counts
        (match (map-get? proposals proposal-id)
            proposal (begin
                (if vote-for
                    (map-set proposals proposal-id
                        (merge proposal { votes-for: (+ (get votes-for proposal) u1) }))
                    (map-set proposals proposal-id
                        (merge proposal { votes-against: (+ (get votes-against proposal) u1) }))
                )
                (ok true)
            )
            ERR_PROPOSAL_NOT_FOUND
        )
    )
)

;; Execute a proposal after voting ends
(define-public (execute-proposal (proposal-id uint))
    (begin
        (asserts! (proposal-exists proposal-id) ERR_PROPOSAL_NOT_FOUND)
        (asserts! (is-voting-ended proposal-id) ERR_VOTING_ACTIVE)

        (match (map-get? proposals proposal-id)
            proposal (begin
                (asserts! (not (get executed proposal)) ERR_ALREADY_EXECUTED)

                (let (
                    (votes-for (get votes-for proposal))
                    (votes-against (get votes-against proposal))
                    (has-quorum (quorum-met votes-for votes-against))
                    (has-majority (> votes-for votes-against))
                    (proposal-passed (and has-quorum has-majority))
                )
                    (asserts! has-quorum ERR_INSUFFICIENT_QUORUM)
                    (asserts! proposal-passed ERR_PROPOSAL_REJECTED)

                    (map-set proposals proposal-id
                        (merge proposal {
                            executed: true,
                            passed: proposal-passed
                        })
                    )
                    (ok proposal-passed)
                )
            )
            ERR_PROPOSAL_NOT_FOUND
        )
    )
)

;; ========================================
;; Read-Only Functions
;; ========================================

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get faculty member details
(define-read-only (get-faculty-member (address principal))
    (map-get? faculty-members address)
)

;; Check if address is active faculty
(define-read-only (is-active-faculty (address principal))
    (is-faculty-member address)
)

;; Get vote for a specific proposal and voter
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get total faculty count
(define-read-only (get-faculty-count)
    (var-get faculty-count)
)

;; Check if voting is currently active for a proposal
(define-read-only (check-voting-active (proposal-id uint))
    (is-voting-active proposal-id)
)

;; Check if voting has ended for a proposal
(define-read-only (check-voting-ended (proposal-id uint))
    (is-voting-ended proposal-id)
)

;; Get proposal type name
(define-read-only (get-proposal-type-name (proposal-type uint))
    (if (is-eq proposal-type PROPOSAL_TYPE_CURRICULUM)
        (some "Curriculum")
        (if (is-eq proposal-type PROPOSAL_TYPE_METHODOLOGY)
            (some "Methodology")
            (if (is-eq proposal-type PROPOSAL_TYPE_POLICY)
                (some "Policy")
                none
            )
        )
    )
)

;; Calculate voting results for a proposal
(define-read-only (get-voting-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (some {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
            quorum-met: (quorum-met (get votes-for proposal) (get votes-against proposal)),
            voting-ended: (> stacks-block-height (get end-block proposal)),
            executed: (get executed proposal),
            passed: (get passed proposal)
        })
        none
    )
)

;; Get contract owner
(define-read-only (get-contract-owner)
    CONTRACT_OWNER
)
