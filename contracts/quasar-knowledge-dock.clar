;; quasar-knowledge-dock - repository system for managing scientific theorems and research findings
;; Enables secure tracking of academic discoveries and theoretical breakthroughs

;; =========================================
;; Core System Constants
;; =========================================
;; Primary administrative authority
(define-constant VAULT-ADMINISTRATOR tx-sender)

;; System Error Response Codes
(define-constant ERROR-THEOREM-COMPLEXITY-OUT-OF-BOUNDS (err u304))
(define-constant ERROR-RESEARCHER-AUTHORIZATION-DENIED (err u305))
(define-constant ERROR-INVALID-THEORY-BENEFICIARY (err u306))
(define-constant ERROR-ADMIN-PRIVILEGE-REQUIRED (err u307))
(define-constant ERROR-ACCESS-CREDENTIALS-MISSING (err u308))
(define-constant ERROR-THEOREM-RECORD-MISSING (err u301))
(define-constant ERROR-THEOREM-ALREADY-REGISTERED (err u302))
(define-constant ERROR-THEOREM-DESCRIPTOR-INVALID (err u303))

;; =========================================
;; State Variables and Data Maps
;; =========================================
;; Global theorem identification counter
(define-data-var theorem-sequence-number uint u0)

;; Access control matrix for theorem viewing
(define-map researcher-access-matrix
  { theorem-id: uint, researcher-wallet: principal }
  { viewing-permitted: bool }
)

;; Primary theorem storage repository
(define-map quantum-theorem-repository
  { theorem-id: uint }
  {
    descriptor: (string-ascii 64),
    research-author: principal,
    complexity-rating: uint,
    registration-block: uint,
    research-summary: (string-ascii 128),
    subject-categories: (list 10 (string-ascii 32))
  }
)

;; =========================================
;; Private Utility Functions
;; =========================================
;; Confirms existence of theorem in repository
(define-private (theorem-record-exists? (theorem-id uint))
  (is-some (map-get? quantum-theorem-repository { theorem-id: theorem-id }))
)

;; Validates researcher ownership of theorem
(define-private (confirm-research-ownership? (theorem-id uint) (researcher-wallet principal))
  (match (map-get? quantum-theorem-repository { theorem-id: theorem-id })
    theorem-data (is-eq (get research-author theorem-data) researcher-wallet)
    false
  )
)

;; Advances theorem counter and returns previous value
(define-private (advance-theorem-sequence)
  (let ((current-sequence (var-get theorem-sequence-number)))
    (var-set theorem-sequence-number (+ current-sequence u1))
    (ok current-sequence)
  )
)

;; Text field boundary validation
(define-private (verify-text-boundaries (text-field (string-ascii 64)) (minimum-chars uint) (maximum-chars uint))
  (and 
    (>= (len text-field) minimum-chars)
    (<= (len text-field) maximum-chars)
  )
)

;; Extracts complexity rating from theorem record
(define-private (extract-complexity-score (theorem-id uint))
  (default-to u0 
    (get complexity-rating 
      (map-get? quantum-theorem-repository { theorem-id: theorem-id })
    )
  )
)

;; Subject category format validation
(define-private (verify-category-format? (category (string-ascii 32)))
  (and 
    (> (len category) u0)
    (< (len category) u33)
  )
)

;; Complete subject category list validation
(define-private (verify-all-categories? (category-list (list 10 (string-ascii 32))))
  (and
    (> (len category-list) u0)
    (<= (len category-list) u10)
    (is-eq (len (filter verify-category-format? category-list)) (len category-list))
  )
)

;; =========================================
;; Public Interface Functions
;; =========================================
;; Registers new theorem in the quantum vault
(define-public (register-quantum-theorem (descriptor (string-ascii 64)) (complexity-rating uint) (research-summary (string-ascii 128)) (subject-categories (list 10 (string-ascii 32))))
  (let
    (
      (new-theorem-identifier (+ (var-get theorem-sequence-number) u1))
    )
    ;; Input validation checks
    (asserts! (and (> (len descriptor) u0) (< (len descriptor) u65)) ERROR-THEOREM-DESCRIPTOR-INVALID)
    (asserts! (and (> complexity-rating u0) (< complexity-rating u1000000000)) ERROR-THEOREM-COMPLEXITY-OUT-OF-BOUNDS)
    (asserts! (and (> (len research-summary) u0) (< (len research-summary) u129)) ERROR-THEOREM-DESCRIPTOR-INVALID)
    (asserts! (verify-all-categories? subject-categories) ERROR-THEOREM-DESCRIPTOR-INVALID)

    ;; Store theorem data in repository
    (map-insert quantum-theorem-repository
      { theorem-id: new-theorem-identifier }
      {
        descriptor: descriptor,
        research-author: tx-sender,
        complexity-rating: complexity-rating,
        registration-block: block-height,
        research-summary: research-summary,
        subject-categories: subject-categories
      }
    )

    ;; Grant access rights to theorem author
    (map-insert researcher-access-matrix
      { theorem-id: new-theorem-identifier, researcher-wallet: tx-sender }
      { viewing-permitted: true }
    )

    ;; Update global sequence counter
    (var-set theorem-sequence-number new-theorem-identifier)
    (ok new-theorem-identifier)
  )
)

;; Retrieves research summary for specified theorem
(define-public (retrieve-research-summary (theorem-id uint))
  (let
    (
      (theorem-data (unwrap! (map-get? quantum-theorem-repository { theorem-id: theorem-id }) ERROR-THEOREM-RECORD-MISSING))
    )
    (ok (get research-summary theorem-data))
  )
)

;; Confirms researcher access permissions for theorem
(define-public (confirm-researcher-access (theorem-id uint) (researcher-wallet principal))
  (let
    (
      (access-record (map-get? researcher-access-matrix { theorem-id: theorem-id, researcher-wallet: researcher-wallet }))
    )
    (ok (is-some access-record))
  )
)

;; Counts subject categories for specified theorem
(define-public (enumerate-theorem-categories (theorem-id uint))
  (let
    (
      (theorem-data (unwrap! (map-get? quantum-theorem-repository { theorem-id: theorem-id }) ERROR-THEOREM-RECORD-MISSING))
    )
    (ok (len (get subject-categories theorem-data)))
  )
)

;; Validates theorem descriptor format requirements
(define-public (validate-descriptor-format (descriptor (string-ascii 64)))
  (ok (and (> (len descriptor) u0) (<= (len descriptor) u64)))
)

;; Modifies complete theorem record with new data
(define-public (update-theorem-metadata (theorem-id uint) (updated-descriptor (string-ascii 64)) (updated-complexity uint) (updated-summary (string-ascii 128)) (updated-categories (list 10 (string-ascii 32))))
  (let
    (
      (theorem-data (unwrap! (map-get? quantum-theorem-repository { theorem-id: theorem-id }) ERROR-THEOREM-RECORD-MISSING))
    )
    ;; Authorization and input validation
    (asserts! (theorem-record-exists? theorem-id) ERROR-THEOREM-RECORD-MISSING)
    (asserts! (is-eq (get research-author theorem-data) tx-sender) ERROR-RESEARCHER-AUTHORIZATION-DENIED)
    (asserts! (and (> (len updated-descriptor) u0) (< (len updated-descriptor) u65)) ERROR-THEOREM-DESCRIPTOR-INVALID)
    (asserts! (and (> updated-complexity u0) (< updated-complexity u1000000000)) ERROR-THEOREM-COMPLEXITY-OUT-OF-BOUNDS)
    (asserts! (and (> (len updated-summary) u0) (< (len updated-summary) u129)) ERROR-THEOREM-DESCRIPTOR-INVALID)
    (asserts! (verify-all-categories? updated-categories) ERROR-THEOREM-DESCRIPTOR-INVALID)

    ;; Execute comprehensive theorem record update
    (map-set quantum-theorem-repository
      { theorem-id: theorem-id }
      (merge theorem-data { 
        descriptor: updated-descriptor, 
        complexity-rating: updated-complexity, 
        research-summary: updated-summary, 
        subject-categories: updated-categories 
      })
    )
    (ok true)
  )
)

;; Transfers theorem ownership to different researcher
(define-public (reassign-theorem-ownership (theorem-id uint) (target-researcher principal))
  (let
    (
      (theorem-data (unwrap! (map-get? quantum-theorem-repository { theorem-id: theorem-id }) ERROR-THEOREM-RECORD-MISSING))
    )
    (asserts! (theorem-record-exists? theorem-id) ERROR-THEOREM-RECORD-MISSING)
    (asserts! (is-eq (get research-author theorem-data) tx-sender) ERROR-RESEARCHER-AUTHORIZATION-DENIED)

    ;; Execute ownership transfer
    (map-set quantum-theorem-repository
      { theorem-id: theorem-id }
      (merge theorem-data { research-author: target-researcher })
    )
    (ok true)
  )
)

;; Permanently removes theorem from quantum vault
(define-public (purge-theorem-record (theorem-id uint))
  (let
    (
      (theorem-data (unwrap! (map-get? quantum-theorem-repository { theorem-id: theorem-id }) ERROR-THEOREM-RECORD-MISSING))
    )
    (asserts! (theorem-record-exists? theorem-id) ERROR-THEOREM-RECORD-MISSING)
    (asserts! (is-eq (get research-author theorem-data) tx-sender) ERROR-RESEARCHER-AUTHORIZATION-DENIED)

    ;; Execute permanent theorem removal
    (map-delete quantum-theorem-repository { theorem-id: theorem-id })
    (ok true)
  )
)

