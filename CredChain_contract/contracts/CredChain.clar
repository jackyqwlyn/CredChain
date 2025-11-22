;; title: CredChain
;; version: 1.0.0
;; summary: Blockchain credential validation protocol for skill certification
;; description: Professional competency recognition through staked validator networks and reputation scoring

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-stake (err u103))
(define-constant err-not-validator (err u104))
(define-constant err-already-validated (err u105))
(define-constant err-invalid-score (err u106))
(define-constant err-credential-revoked (err u107))
(define-constant err-unauthorized (err u108))

;; Minimum stake required to become a validator (in microSTX)
(define-constant min-validator-stake u1000000)

;; data vars
(define-data-var next-credential-id uint u1)
(define-data-var next-validator-id uint u1)

;; data maps

;; Validator registry
(define-map validators
  { validator-id: uint }
  {
    address: principal,
    stake: uint,
    reputation-score: uint,
    total-validations: uint,
    active: bool
  }
)

;; Validator address to ID mapping
(define-map validator-addresses
  { address: principal }
  { validator-id: uint }
)

;; Credentials issued
(define-map credentials
  { credential-id: uint }
  {
    holder: principal,
    skill-type: (string-ascii 50),
    issuer: principal,
    issued-at: uint,
    revoked: bool,
    validation-count: uint,
    total-validator-score: uint
  }
)

;; Credential validations by validators
(define-map credential-validations
  { credential-id: uint, validator-id: uint }
  {
    validated: bool,
    validation-score: uint,
    validated-at: uint
  }
)

;; Holder credentials mapping
(define-map holder-credentials
  { holder: principal, credential-index: uint }
  { credential-id: uint }
)

;; Holder credential counts
(define-map holder-credential-counts
  { holder: principal }
  { count: uint }
)

;; public functions

;; Register as a validator by staking STX
(define-public (register-validator (stake-amount uint))
  (let
    (
      (validator-id (var-get next-validator-id))
    )
    (asserts! (>= stake-amount min-validator-stake) err-insufficient-stake)
    (asserts! (is-none (map-get? validator-addresses { address: tx-sender })) err-already-exists)

    ;; Transfer stake to contract
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))

    ;; Register validator
    (map-set validators
      { validator-id: validator-id }
      {
        address: tx-sender,
        stake: stake-amount,
        reputation-score: u100,
        total-validations: u0,
        active: true
      }
    )

    (map-set validator-addresses
      { address: tx-sender }
      { validator-id: validator-id }
    )

    (var-set next-validator-id (+ validator-id u1))
    (ok validator-id)
  )
)

;; Issue a new credential
(define-public (issue-credential (holder principal) (skill-type (string-ascii 50)))
  (let
    (
      (credential-id (var-get next-credential-id))
      (holder-count (default-to u0 (get count (map-get? holder-credential-counts { holder: holder }))))
    )
    ;; Create credential
    (map-set credentials
      { credential-id: credential-id }
      {
        holder: holder,
        skill-type: skill-type,
        issuer: tx-sender,
        issued-at: stacks-block-height,
        revoked: false,
        validation-count: u0,
        total-validator-score: u0
      }
    )

    ;; Add to holder's credentials
    (map-set holder-credentials
      { holder: holder, credential-index: holder-count }
      { credential-id: credential-id }
    )

    (map-set holder-credential-counts
      { holder: holder }
      { count: (+ holder-count u1) }
    )

    (var-set next-credential-id (+ credential-id u1))
    (ok credential-id)
  )
)

;; Validate a credential as a registered validator
(define-public (validate-credential (credential-id uint) (validation-score uint))
  (let
    (
      (validator-data (map-get? validator-addresses { address: tx-sender }))
      (credential-data (map-get? credentials { credential-id: credential-id }))
    )
    (asserts! (is-some validator-data) err-not-validator)
    (asserts! (is-some credential-data) err-not-found)

    (let
      (
        (validator-id (get validator-id (unwrap-panic validator-data)))
        (validator-info (unwrap-panic (map-get? validators { validator-id: validator-id })))
        (cred-info (unwrap-panic credential-data))
        (existing-validation (map-get? credential-validations { credential-id: credential-id, validator-id: validator-id }))
      )
      (asserts! (get active validator-info) err-not-validator)
      (asserts! (not (get revoked cred-info)) err-credential-revoked)
      (asserts! (is-none existing-validation) err-already-validated)
      (asserts! (and (>= validation-score u1) (<= validation-score u100)) err-invalid-score)

      ;; Record validation
      (map-set credential-validations
        { credential-id: credential-id, validator-id: validator-id }
        {
          validated: true,
          validation-score: validation-score,
          validated-at: stacks-block-height
        }
      )

      ;; Update credential stats
      (map-set credentials
        { credential-id: credential-id }
        (merge cred-info {
          validation-count: (+ (get validation-count cred-info) u1),
          total-validator-score: (+ (get total-validator-score cred-info) validation-score)
        })
      )

      ;; Update validator stats and reputation
      (map-set validators
        { validator-id: validator-id }
        (merge validator-info {
          total-validations: (+ (get total-validations validator-info) u1),
          reputation-score: (calculate-new-reputation (get reputation-score validator-info) validation-score)
        })
      )

      (ok true)
    )
  )
)

;; Revoke a credential (only issuer can revoke)
(define-public (revoke-credential (credential-id uint))
  (let
    (
      (credential-data (map-get? credentials { credential-id: credential-id }))
    )
    (asserts! (is-some credential-data) err-not-found)

    (let
      (
        (cred-info (unwrap-panic credential-data))
      )
      (asserts! (is-eq tx-sender (get issuer cred-info)) err-unauthorized)
      (asserts! (not (get revoked cred-info)) err-credential-revoked)

      (map-set credentials
        { credential-id: credential-id }
        (merge cred-info { revoked: true })
      )

      (ok true)
    )
  )
)

;; Increase validator stake
(define-public (increase-stake (additional-stake uint))
  (let
    (
      (validator-data (map-get? validator-addresses { address: tx-sender }))
    )
    (asserts! (is-some validator-data) err-not-validator)

    (let
      (
        (validator-id (get validator-id (unwrap-panic validator-data)))
        (validator-info (unwrap-panic (map-get? validators { validator-id: validator-id })))
      )
      ;; Transfer additional stake
      (try! (stx-transfer? additional-stake tx-sender (as-contract tx-sender)))

      ;; Update stake
      (map-set validators
        { validator-id: validator-id }
        (merge validator-info {
          stake: (+ (get stake validator-info) additional-stake)
        })
      )

      (ok true)
    )
  )
)

;; Deactivate validator (keeps stake locked)
(define-public (deactivate-validator)
  (let
    (
      (validator-data (map-get? validator-addresses { address: tx-sender }))
    )
    (asserts! (is-some validator-data) err-not-validator)

    (let
      (
        (validator-id (get validator-id (unwrap-panic validator-data)))
        (validator-info (unwrap-panic (map-get? validators { validator-id: validator-id })))
      )
      (map-set validators
        { validator-id: validator-id }
        (merge validator-info { active: false })
      )

      (ok true)
    )
  )
)

;; read only functions

;; Get credential details
(define-read-only (get-credential (credential-id uint))
  (ok (map-get? credentials { credential-id: credential-id }))
)

;; Get validator details
(define-read-only (get-validator (validator-id uint))
  (ok (map-get? validators { validator-id: validator-id }))
)

;; Get validator by address
(define-read-only (get-validator-by-address (address principal))
  (match (map-get? validator-addresses { address: address })
    validator-data (ok (map-get? validators { validator-id: (get validator-id validator-data) }))
    (ok none)
  )
)

;; Get credential validation by specific validator
(define-read-only (get-credential-validation (credential-id uint) (validator-id uint))
  (ok (map-get? credential-validations { credential-id: credential-id, validator-id: validator-id }))
)

;; Calculate credential trust score (average of validator scores)
(define-read-only (get-credential-trust-score (credential-id uint))
  (match (map-get? credentials { credential-id: credential-id })
    cred-info
      (if (> (get validation-count cred-info) u0)
        (ok (some (/ (get total-validator-score cred-info) (get validation-count cred-info))))
        (ok (some u0))
      )
    (ok none)
  )
)

;; Get holder credential count
(define-read-only (get-holder-credential-count (holder principal))
  (ok (default-to u0 (get count (map-get? holder-credential-counts { holder: holder }))))
)

;; Get credential ID by holder and index
(define-read-only (get-holder-credential (holder principal) (index uint))
  (ok (map-get? holder-credentials { holder: holder, credential-index: index }))
)

;; Check if address is an active validator
(define-read-only (is-active-validator (address principal))
  (match (map-get? validator-addresses { address: address })
    validator-data
      (match (map-get? validators { validator-id: (get validator-id validator-data) })
        validator-info (ok (get active validator-info))
        (ok false)
      )
    (ok false)
  )
)

;; private functions

;; Calculate new reputation score based on validation activity
(define-private (calculate-new-reputation (current-reputation uint) (validation-score uint))
  (let
    (
      ;; Weighted average: 90% current, 10% new validation
      (weighted-current (* current-reputation u9))
      (weighted-new validation-score)
      (new-score (/ (+ weighted-current weighted-new) u10))
    )
    (if (> new-score u100) u100 new-score)
  )
)
