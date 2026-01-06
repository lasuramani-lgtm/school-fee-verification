;; School Fee Payment Verification System
;; Ensures tuition payments reach verified schools directly

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-school-exists (err u102))
(define-constant err-school-not-found (err u103))
(define-constant err-not-verified (err u104))
(define-constant err-payment-not-found (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-already-processed (err u107))
(define-constant err-already-verified (err u108))
(define-constant err-enrollment-pending (err u109))
(define-constant err-invalid-status (err u110))
(define-constant err-refund-not-allowed (err u111))
(define-constant err-transfer-failed (err u112))
(define-constant err-not-initialized (err u113))
(define-constant err-already-initialized (err u114))

;; Payment status codes
(define-constant status-pending u1)
(define-constant status-confirmed u2)
(define-constant status-completed u3)
(define-constant status-refunded u4)
(define-constant status-disputed u5)

;; Data Variables
(define-data-var verification-authority (optional principal) none)
(define-data-var contract-initialized bool false)
(define-data-var total-schools uint u0)
(define-data-var total-payments uint u0)
(define-data-var total-volume uint u0)

;; Data Maps
(define-map schools
  principal
  {
    name: (string-ascii 100),
    registration-number: (string-ascii 50),
    contact-info: (string-ascii 200),
    verified: bool,
    registration-block: uint,
    verification-block: uint,
    total-received: uint,
    active: bool
  }
)

(define-map payments
  uint
  {
    payment-id: uint,
    payer: principal,
    school: principal,
    student-id: (string-ascii 50),
    student-name: (string-ascii 100),
    amount: uint,
    academic-year: (string-ascii 20),
    semester: (string-ascii 20),
    status: uint,
    submission-block: uint,
    confirmation-block: uint,
    completion-block: uint,
    notes: (string-ascii 200)
  }
)

(define-map student-payment-history
  { student-id: (string-ascii 50), school: principal }
  { payment-ids: (list 50 uint), total-paid: uint }
)

(define-map school-pending-balance
  principal
  uint
)

(define-map payment-disputes
  uint
  {
    disputed-by: principal,
    dispute-reason: (string-ascii 300),
    dispute-block: uint,
    resolved: bool
  }
)

;; Authorization check
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-verification-authority)
  (match (var-get verification-authority)
    authority (is-eq tx-sender authority)
    false
  )
)

;; Initialize contract
(define-public (initialize (authority principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (not (var-get contract-initialized)) err-already-initialized)
    (var-set verification-authority (some authority))
    (var-set contract-initialized true)
    (ok true)
  )
)

;; School Registration
(define-public (register-school 
  (name (string-ascii 100))
  (registration-number (string-ascii 50))
  (contact-info (string-ascii 200)))
  (let
    (
      (school-address tx-sender)
    )
    (asserts! (var-get contract-initialized) err-not-initialized)
    (asserts! (is-none (map-get? schools school-address)) err-school-exists)
    (map-set schools school-address
      {
        name: name,
        registration-number: registration-number,
        contact-info: contact-info,
        verified: false,
        registration-block: burn-block-height,
        verification-block: u0,
        total-received: u0,
        active: true
      }
    )
    (var-set total-schools (+ (var-get total-schools) u1))
    (ok true)
  )
)

;; Verify School
(define-public (verify-school (school principal))
  (let
    (
      (school-data (unwrap! (map-get? schools school) err-school-not-found))
    )
    (asserts! (or (is-contract-owner) (is-verification-authority)) err-not-authorized)
    (asserts! (not (get verified school-data)) err-already-verified)
    (map-set schools school
      (merge school-data {
        verified: true,
        verification-block: burn-block-height
      })
    )
    (ok true)
  )
)

;; Revoke School Verification
(define-public (revoke-school (school principal))
  (let
    (
      (school-data (unwrap! (map-get? schools school) err-school-not-found))
    )
    (asserts! (or (is-contract-owner) (is-verification-authority)) err-not-authorized)
    (map-set schools school
      (merge school-data {
        verified: false,
        active: false
      })
    )
    (ok true)
  )
)

;; Submit Payment
(define-public (submit-payment
  (school principal)
  (student-id (string-ascii 50))
  (student-name (string-ascii 100))
  (amount uint)
  (academic-year (string-ascii 20))
  (semester (string-ascii 20))
  (notes (string-ascii 200)))
  (let
    (
      (payment-id (+ (var-get total-payments) u1))
      (school-data (unwrap! (map-get? schools school) err-school-not-found))
      (student-key { student-id: student-id, school: school })
      (history (default-to { payment-ids: (list), total-paid: u0 } 
                            (map-get? student-payment-history student-key)))
    )
    (asserts! (get verified school-data) err-not-verified)
    (asserts! (get active school-data) err-not-verified)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX from payer to contract
    (unwrap! (stx-transfer? amount tx-sender (as-contract tx-sender)) err-transfer-failed)
    
    ;; Create payment record
    (map-set payments payment-id
      {
        payment-id: payment-id,
        payer: tx-sender,
        school: school,
        student-id: student-id,
        student-name: student-name,
        amount: amount,
        academic-year: academic-year,
        semester: semester,
        status: status-pending,
        submission-block: burn-block-height,
        confirmation-block: u0,
        completion-block: u0,
        notes: notes
      }
    )
    
    ;; Update student payment history
    (map-set student-payment-history student-key
      {
        payment-ids: (unwrap! (as-max-len? (append (get payment-ids history) payment-id) u50) err-invalid-status),
        total-paid: (+ (get total-paid history) amount)
      }
    )
    
    ;; Update pending balance
    (map-set school-pending-balance school
      (+ (default-to u0 (map-get? school-pending-balance school)) amount)
    )
    
    (var-set total-payments payment-id)
    (var-set total-volume (+ (var-get total-volume) amount))
    (ok payment-id)
  )
)

;; Confirm Enrollment
(define-public (confirm-enrollment (payment-id uint))
  (let
    (
      (payment-data (unwrap! (map-get? payments payment-id) err-payment-not-found))
    )
    (asserts! (is-eq tx-sender (get school payment-data)) err-not-authorized)
    (asserts! (is-eq (get status payment-data) status-pending) err-already-processed)
    
    (map-set payments payment-id
      (merge payment-data {
        status: status-confirmed,
        confirmation-block: burn-block-height
      })
    )
    (ok true)
  )
)

;; Release Payment to School
(define-public (release-payment (payment-id uint))
  (let
    (
      (payment-data (unwrap! (map-get? payments payment-id) err-payment-not-found))
      (school-data (unwrap! (map-get? schools (get school payment-data)) err-school-not-found))
      (amount (get amount payment-data))
      (school (get school payment-data))
    )
    (asserts! (is-eq (get status payment-data) status-confirmed) err-invalid-status)
    (asserts! (get verified school-data) err-not-verified)
    
    ;; Transfer STX from contract to school
    (unwrap! (as-contract (stx-transfer? amount tx-sender school)) err-transfer-failed)
    
    ;; Update payment status
    (map-set payments payment-id
      (merge payment-data {
        status: status-completed,
        completion-block: burn-block-height
      })
    )
    
    ;; Update school total received
    (map-set schools school
      (merge school-data {
        total-received: (+ (get total-received school-data) amount)
      })
    )
    
    ;; Update pending balance
    (map-set school-pending-balance school
      (- (default-to u0 (map-get? school-pending-balance school)) amount)
    )
    
    (ok true)
  )
)

;; Request Refund
(define-public (request-refund (payment-id uint) (reason (string-ascii 300)))
  (let
    (
      (payment-data (unwrap! (map-get? payments payment-id) err-payment-not-found))
    )
    (asserts! (is-eq tx-sender (get payer payment-data)) err-not-authorized)
    (asserts! (or (is-eq (get status payment-data) status-pending)
                  (is-eq (get status payment-data) status-confirmed)) 
              err-refund-not-allowed)
    
    (map-set payment-disputes payment-id
      {
        disputed-by: tx-sender,
        dispute-reason: reason,
        dispute-block: burn-block-height,
        resolved: false
      }
    )
    
    (map-set payments payment-id
      (merge payment-data { status: status-disputed })
    )
    
    (ok true)
  )
)

;; Process Refund
(define-public (process-refund (payment-id uint) (approve bool))
  (let
    (
      (payment-data (unwrap! (map-get? payments payment-id) err-payment-not-found))
      (dispute-data (unwrap! (map-get? payment-disputes payment-id) err-payment-not-found))
      (amount (get amount payment-data))
      (payer (get payer payment-data))
      (school (get school payment-data))
    )
    (asserts! (or (is-contract-owner) (is-verification-authority)) err-not-authorized)
    (asserts! (is-eq (get status payment-data) status-disputed) err-invalid-status)
    (asserts! (not (get resolved dispute-data)) err-already-processed)
    
    (if approve
      (begin
        ;; Transfer STX back to payer
        (unwrap! (as-contract (stx-transfer? amount tx-sender payer)) err-transfer-failed)
        
        ;; Update payment status
        (map-set payments payment-id
          (merge payment-data { status: status-refunded })
        )
        
        ;; Update pending balance
        (map-set school-pending-balance school
          (- (default-to u0 (map-get? school-pending-balance school)) amount)
        )
        
        ;; Mark dispute as resolved
        (map-set payment-disputes payment-id
          (merge dispute-data { resolved: true })
        )
        (ok true)
      )
      (begin
        ;; Reject refund - restore to confirmed status
        (map-set payments payment-id
          (merge payment-data { status: status-confirmed })
        )
        (map-set payment-disputes payment-id
          (merge dispute-data { resolved: true })
        )
        (ok false)
      )
    )
  )
)

;; Read-only functions

(define-read-only (get-school-info (school principal))
  (ok (map-get? schools school))
)

(define-read-only (get-payment-details (payment-id uint))
  (ok (map-get? payments payment-id))
)

(define-read-only (get-student-payment-history (student-id (string-ascii 50)) (school principal))
  (ok (map-get? student-payment-history { student-id: student-id, school: school }))
)

(define-read-only (get-school-pending-balance (school principal))
  (ok (default-to u0 (map-get? school-pending-balance school)))
)

(define-read-only (is-school-verified (school principal))
  (match (map-get? schools school)
    school-data (ok (and (get verified school-data) (get active school-data)))
    (ok false)
  )
)

(define-read-only (get-payment-dispute (payment-id uint))
  (ok (map-get? payment-disputes payment-id))
)

(define-read-only (get-contract-stats)
  (ok {
    total-schools: (var-get total-schools),
    total-payments: (var-get total-payments),
    total-volume: (var-get total-volume),
    initialized: (var-get contract-initialized)
  })
)

(define-read-only (get-verification-authority)
  (ok (var-get verification-authority))
)

(define-read-only (check-payment-status (payment-id uint))
  (match (map-get? payments payment-id)
    payment-data (ok (get status payment-data))
    err-payment-not-found
  )
)

;; title: school-fee-verification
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

