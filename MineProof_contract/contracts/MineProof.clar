;; title: MineProof
;; version: 1.0.0
;; summary: Tokenizes mineral batches with on-chain origin verification
;; description: A smart contract for tracking and verifying the ethical sourcing
;;              of mineral batches through tokenization and on-chain verification

;; traits
;;

;; token definitions
;; NFT for mineral batch certificates
(define-non-fungible-token mineral-batch-token uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-batch-not-found (err u102))
(define-constant err-batch-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-verifier-not-registered (err u105))
(define-constant err-already-verified (err u106))
(define-constant err-invalid-input (err u107))

;; Batch status constants
(define-constant status-pending u0)
(define-constant status-verified u1)
(define-constant status-rejected u2)
(define-constant status-transferred u3)

;; data vars
(define-data-var batch-id-nonce uint u0)
(define-data-var total-verified-batches uint u0)

;; data maps
;; Stores mineral batch information
(define-map mineral-batches
    uint
    {
        origin-country: (string-ascii 64),
        origin-region: (string-ascii 128),
        mineral-type: (string-ascii 64),
        weight-kg: uint,
        extraction-date: uint,
        registered-by: principal,
        registration-block: uint,
        status: uint,
        verification-count: uint,
        metadata-hash: (buff 32)
    }
)

;; Stores verification records for each batch
(define-map batch-verifications
    { batch-id: uint, verifier: principal }
    {
        verified-at: uint,
        verification-notes: (string-ascii 256),
        is-approved: bool
    }
)

;; Registered verifiers who can approve mineral batches
(define-map registered-verifiers
    principal
    {
        name: (string-ascii 64),
        organization: (string-ascii 128),
        registered-at: uint,
        is-active: bool,
        verifications-count: uint
    }
)

;; Track batch ownership history for transparency
(define-map ownership-history
    { batch-id: uint, index: uint }
    {
        owner: principal,
        transferred-at: uint
    }
)

;; Track ownership history count per batch
(define-map ownership-history-count
    uint
    uint
)

;; public functions

;; Register a new mineral batch
(define-public (register-batch
    (origin-country (string-ascii 64))
    (origin-region (string-ascii 128))
    (mineral-type (string-ascii 64))
    (weight-kg uint)
    (extraction-date uint)
    (metadata-hash (buff 32)))
    (let
        (
            (new-batch-id (+ (var-get batch-id-nonce) u1))
        )
        ;; Validate inputs
        (asserts! (> weight-kg u0) err-invalid-input)
        (asserts! (> (len origin-country) u0) err-invalid-input)
        (asserts! (> (len mineral-type) u0) err-invalid-input)

        ;; Create the batch record
        (map-set mineral-batches new-batch-id {
            origin-country: origin-country,
            origin-region: origin-region,
            mineral-type: mineral-type,
            weight-kg: weight-kg,
            extraction-date: extraction-date,
            registered-by: tx-sender,
            registration-block: stacks-block-height,
            status: status-pending,
            verification-count: u0,
            metadata-hash: metadata-hash
        })

        ;; Mint NFT token for the batch
        (try! (nft-mint? mineral-batch-token new-batch-id tx-sender))

        ;; Initialize ownership history
        (map-set ownership-history { batch-id: new-batch-id, index: u0 } {
            owner: tx-sender,
            transferred-at: stacks-block-height
        })
        (map-set ownership-history-count new-batch-id u1)

        ;; Update nonce
        (var-set batch-id-nonce new-batch-id)

        (ok new-batch-id)
    )
)

;; Register a new verifier (owner only)
(define-public (register-verifier
    (verifier principal)
    (name (string-ascii 64))
    (organization (string-ascii 128)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> (len name) u0) err-invalid-input)

        (map-set registered-verifiers verifier {
            name: name,
            organization: organization,
            registered-at: stacks-block-height,
            is-active: true,
            verifications-count: u0
        })

        (ok true)
    )
)

;; Deactivate a verifier (owner only)
(define-public (deactivate-verifier (verifier principal))
    (let
        (
            (verifier-data (unwrap! (map-get? registered-verifiers verifier) err-verifier-not-registered))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set registered-verifiers verifier (merge verifier-data { is-active: false }))

        (ok true)
    )
)

;; Verify a mineral batch (verifier only)
(define-public (verify-batch
    (batch-id uint)
    (is-approved bool)
    (verification-notes (string-ascii 256)))
    (let
        (
            (batch (unwrap! (map-get? mineral-batches batch-id) err-batch-not-found))
            (verifier-data (unwrap! (map-get? registered-verifiers tx-sender) err-verifier-not-registered))
            (current-verification-count (get verification-count batch))
        )
        ;; Check verifier is active
        (asserts! (get is-active verifier-data) err-not-authorized)

        ;; Check batch is still pending
        (asserts! (is-eq (get status batch) status-pending) err-invalid-status)

        ;; Check verifier hasn't already verified this batch
        (asserts! (is-none (map-get? batch-verifications { batch-id: batch-id, verifier: tx-sender })) err-already-verified)

        ;; Record verification
        (map-set batch-verifications { batch-id: batch-id, verifier: tx-sender } {
            verified-at: stacks-block-height,
            verification-notes: verification-notes,
            is-approved: is-approved
        })

        ;; Update batch verification count
        (map-set mineral-batches batch-id (merge batch {
            verification-count: (+ current-verification-count u1),
            status: (if is-approved status-verified status-rejected)
        }))

        ;; Update verifier stats
        (map-set registered-verifiers tx-sender (merge verifier-data {
            verifications-count: (+ (get verifications-count verifier-data) u1)
        }))

        ;; Update total verified batches if approved
        (if is-approved
            (var-set total-verified-batches (+ (var-get total-verified-batches) u1))
            true
        )

        (ok true)
    )
)

;; Transfer batch ownership
(define-public (transfer-batch (batch-id uint) (new-owner principal))
    (let
        (
            (batch (unwrap! (map-get? mineral-batches batch-id) err-batch-not-found))
            (current-owner (unwrap! (nft-get-owner? mineral-batch-token batch-id) err-batch-not-found))
            (history-count (default-to u0 (map-get? ownership-history-count batch-id)))
        )
        ;; Only current owner can transfer
        (asserts! (is-eq tx-sender current-owner) err-not-authorized)

        ;; Batch must be verified to transfer
        (asserts! (is-eq (get status batch) status-verified) err-invalid-status)

        ;; Transfer NFT
        (try! (nft-transfer? mineral-batch-token batch-id tx-sender new-owner))

        ;; Record ownership change
        (map-set ownership-history { batch-id: batch-id, index: history-count } {
            owner: new-owner,
            transferred-at: stacks-block-height
        })
        (map-set ownership-history-count batch-id (+ history-count u1))

        ;; Update batch status
        (map-set mineral-batches batch-id (merge batch { status: status-transferred }))

        (ok true)
    )
)

;; Update batch metadata (owner only, for adding additional documentation)
(define-public (update-batch-metadata (batch-id uint) (new-metadata-hash (buff 32)))
    (let
        (
            (batch (unwrap! (map-get? mineral-batches batch-id) err-batch-not-found))
            (current-owner (unwrap! (nft-get-owner? mineral-batch-token batch-id) err-batch-not-found))
        )
        ;; Only current owner can update metadata
        (asserts! (is-eq tx-sender current-owner) err-not-authorized)

        (map-set mineral-batches batch-id (merge batch { metadata-hash: new-metadata-hash }))

        (ok true)
    )
)

;; read only functions

;; Get batch details
(define-read-only (get-batch (batch-id uint))
    (map-get? mineral-batches batch-id)
)

;; Get batch owner
(define-read-only (get-batch-owner (batch-id uint))
    (nft-get-owner? mineral-batch-token batch-id)
)

;; Get verifier details
(define-read-only (get-verifier (verifier principal))
    (map-get? registered-verifiers verifier)
)

;; Check if an address is an active verifier
(define-read-only (is-active-verifier (verifier principal))
    (match (map-get? registered-verifiers verifier)
        verifier-data (get is-active verifier-data)
        false
    )
)

;; Get verification record for a batch by a specific verifier
(define-read-only (get-batch-verification (batch-id uint) (verifier principal))
    (map-get? batch-verifications { batch-id: batch-id, verifier: verifier })
)

;; Get batch status as string
(define-read-only (get-batch-status-name (batch-id uint))
    (match (map-get? mineral-batches batch-id)
        batch (let ((status (get status batch)))
            (if (is-eq status status-pending)
                (some "pending")
                (if (is-eq status status-verified)
                    (some "verified")
                    (if (is-eq status status-rejected)
                        (some "rejected")
                        (some "transferred")
                    )
                )
            )
        )
        none
    )
)

;; Get total number of registered batches
(define-read-only (get-total-batches)
    (var-get batch-id-nonce)
)

;; Get total number of verified batches
(define-read-only (get-total-verified-batches)
    (var-get total-verified-batches)
)

;; Get ownership history entry
(define-read-only (get-ownership-history-entry (batch-id uint) (index uint))
    (map-get? ownership-history { batch-id: batch-id, index: index })
)

;; Get ownership history count for a batch
(define-read-only (get-ownership-history-count (batch-id uint))
    (default-to u0 (map-get? ownership-history-count batch-id))
)

;; Check if batch is verified
(define-read-only (is-batch-verified (batch-id uint))
    (match (map-get? mineral-batches batch-id)
        batch (is-eq (get status batch) status-verified)
        false
    )
)

;; Get batch origin information
(define-read-only (get-batch-origin (batch-id uint))
    (match (map-get? mineral-batches batch-id)
        batch (some {
            origin-country: (get origin-country batch),
            origin-region: (get origin-region batch),
            extraction-date: (get extraction-date batch)
        })
        none
    )
)

;; private functions
;;
