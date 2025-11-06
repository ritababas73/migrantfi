;; MigrantFi - Blockchain Migrant Worker Wallet
;; A portable payroll system for migrant workers

;; Constants for error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-EMPLOYER-NOT-FOUND (err u105))
(define-constant ERR-INVALID-RECIPIENT (err u106))
(define-constant ERR-PAYMENT-FAILED (err u107))
(define-constant ERR-BENEFICIARY-EXISTS (err u108))
(define-constant ERR-BENEFICIARY-NOT-FOUND (err u109))
(define-constant ERR-EMERGENCY-ONLY (err u110))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data structures for worker information
(define-map workers
  { worker: principal }
  {
    name: (string-ascii 50),
    job-title: (string-ascii 50),
    identity-hash: (string-ascii 64),
    registration-block: uint,
    verified: bool,
    total-earned: uint,
    active: bool
  }
)

;; Data structure for employer information
(define-map employers
  { employer: principal }
  {
    company-name: (string-ascii 100),
    registration-block: uint,
    total-paid: uint,
    active: bool
  }
)

;; Data structure for worker balances
(define-map worker-balances
  { worker: principal }
  { balance: uint }
)

;; Data structure for payment history
(define-map payment-records
  { record-id: uint }
  {
    worker: principal,
    employer: principal,
    amount: uint,
    payment-block: uint,
    payment-type: (string-ascii 20)
  }
)

;; Data structure for beneficiaries
(define-map beneficiaries
  { worker: principal, beneficiary: principal }
  {
    name: (string-ascii 50),
    relationship: (string-ascii 30),
    percentage: uint,
    emergency-access: bool
  }
)

;; Data structure for transfer requests
(define-map transfer-requests
  { request-id: uint }
  {
    sender: principal,
    recipient: principal,
    amount: uint,
    status: (string-ascii 10),
    request-block: uint
  }
)

;; Global variables
(define-data-var next-payment-id uint u1)
(define-data-var next-transfer-id uint u1)
(define-data-var total-workers uint u0)
(define-data-var total-employers uint u0)

;; Worker registration function
(define-public (register-worker (name (string-ascii 50)) (job-title (string-ascii 50)) (identity-hash (string-ascii 64)))
  (let ((worker tx-sender))
    (asserts! (is-none (map-get? workers { worker: worker })) ERR-ALREADY-REGISTERED)
    (map-set workers
      { worker: worker }
      {
        name: name,
        job-title: job-title,
        identity-hash: identity-hash,
        registration-block: stacks-block-height,
        verified: false,
        total-earned: u0,
        active: true
      }
    )
    (map-set worker-balances { worker: worker } { balance: u0 })
    (var-set total-workers (+ (var-get total-workers) u1))
    (ok true)
  )
)

;; Update worker information
(define-public (update-worker-info (new-name (string-ascii 50)) (new-job-title (string-ascii 50)))
  (let ((worker tx-sender))
    (match (map-get? workers { worker: worker })
      worker-data
      (begin
        (map-set workers
          { worker: worker }
          (merge worker-data { name: new-name, job-title: new-job-title })
        )
        (ok true)
      )
      ERR-NOT-REGISTERED
    )
  )
)

;; Verify worker identity (only contract owner)
(define-public (verify-worker-identity (worker principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (match (map-get? workers { worker: worker })
      worker-data
      (begin
        (map-set workers
          { worker: worker }
          (merge worker-data { verified: true })
        )
        (ok true)
      )
      ERR-NOT-REGISTERED
    )
  )
)

;; Register employer
(define-public (register-employer (company-name (string-ascii 100)))
  (let ((employer tx-sender))
    (asserts! (is-none (map-get? employers { employer: employer })) ERR-ALREADY-REGISTERED)
    (map-set employers
      { employer: employer }
      {
        company-name: company-name,
        registration-block: stacks-block-height,
        total-paid: u0,
        active: true
      }
    )
    (var-set total-employers (+ (var-get total-employers) u1))
    (ok true)
  )
)

;; Process payroll payment
(define-public (process-payroll (worker principal) (amount uint))
  (let ((employer tx-sender)
        (payment-id (var-get next-payment-id)))
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-some (map-get? employers { employer: employer })) ERR-EMPLOYER-NOT-FOUND)
    (asserts! (is-some (map-get? workers { worker: worker })) ERR-NOT-REGISTERED)
    
    ;; Transfer STX from employer to contract
    (try! (stx-transfer? amount employer (as-contract tx-sender)))
    
    ;; Update worker balance
    (match (map-get? worker-balances { worker: worker })
      current-balance
      (map-set worker-balances
        { worker: worker }
        { balance: (+ (get balance current-balance) amount) }
      )
      (map-set worker-balances { worker: worker } { balance: amount })
    )
    
    ;; Update worker earnings
    (match (map-get? workers { worker: worker })
      worker-data
      (begin
        (map-set workers
          { worker: worker }
          (merge worker-data { total-earned: (+ (get total-earned worker-data) amount) })
        )
        true
      )
      false
    )
    
    ;; Update employer total paid
    (match (map-get? employers { employer: employer })
      employer-data
      (begin
        (map-set employers
          { employer: employer }
          (merge employer-data { total-paid: (+ (get total-paid employer-data) amount) })
        )
        true
      )
      false
    )
    
    ;; Record payment
    (map-set payment-records
      { record-id: payment-id }
      {
        worker: worker,
        employer: employer,
        amount: amount,
        payment-block: stacks-block-height,
        payment-type: "payroll"
      }
    )
    
    (var-set next-payment-id (+ payment-id u1))
    (ok payment-id)
  )
)

;; Transfer funds between workers
(define-public (transfer-funds (recipient principal) (amount uint))
  (let ((sender tx-sender)
        (transfer-id (var-get next-transfer-id)))
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (not (is-eq sender recipient)) ERR-INVALID-RECIPIENT)
    (asserts! (is-some (map-get? workers { worker: sender })) ERR-NOT-REGISTERED)
    (asserts! (is-some (map-get? workers { worker: recipient })) ERR-NOT-REGISTERED)
    
    ;; Check sender balance
    (let ((sender-balance-data (unwrap! (map-get? worker-balances { worker: sender }) ERR-NOT-REGISTERED)))
      (asserts! (>= (get balance sender-balance-data) amount) ERR-INSUFFICIENT-FUNDS)
      
      ;; Deduct from sender
      (map-set worker-balances
        { worker: sender }
        { balance: (- (get balance sender-balance-data) amount) }
      )
      
      ;; Add to recipient
      (match (map-get? worker-balances { worker: recipient })
        recipient-balance
        (map-set worker-balances
          { worker: recipient }
          { balance: (+ (get balance recipient-balance) amount) }
        )
        (map-set worker-balances { worker: recipient } { balance: amount })
      )
      
      ;; Record transfer
      (map-set transfer-requests
        { request-id: transfer-id }
        {
          sender: sender,
          recipient: recipient,
          amount: amount,
          status: "completed",
          request-block: stacks-block-height
        }
      )
      
      (var-set next-transfer-id (+ transfer-id u1))
      (ok transfer-id)
    )
  )
)

;; Withdraw funds to external address
(define-public (request-withdrawal (amount uint))
  (let ((worker tx-sender))
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-some (map-get? workers { worker: worker })) ERR-NOT-REGISTERED)
    
    ;; Check and update worker balance
    (let ((worker-balance-data (unwrap! (map-get? worker-balances { worker: worker }) ERR-NOT-REGISTERED)))
      (asserts! (>= (get balance worker-balance-data) amount) ERR-INSUFFICIENT-FUNDS)
      
      ;; Transfer STX from contract to worker
      (try! (as-contract (stx-transfer? amount tx-sender worker)))
      
      ;; Update balance
      (map-set worker-balances
        { worker: worker }
        { balance: (- (get balance worker-balance-data) amount) }
      )
    )
    
    (ok true)
  )
)

;; Add beneficiary
(define-public (add-beneficiary (beneficiary principal) (name (string-ascii 50)) (relationship (string-ascii 30)) (percentage uint))
  (let ((worker tx-sender))
    (asserts! (is-some (map-get? workers { worker: worker })) ERR-NOT-REGISTERED)
    (asserts! (<= percentage u100) ERR-INVALID-AMOUNT)
    (asserts! (is-none (map-get? beneficiaries { worker: worker, beneficiary: beneficiary })) ERR-BENEFICIARY-EXISTS)
    
    (map-set beneficiaries
      { worker: worker, beneficiary: beneficiary }
      {
        name: name,
        relationship: relationship,
        percentage: percentage,
        emergency-access: false
      }
    )
    (ok true)
  )
)

;; Emergency transfer by beneficiary
(define-public (emergency-transfer (worker principal))
  (let ((beneficiary tx-sender))
    (match (map-get? beneficiaries { worker: worker, beneficiary: beneficiary })
      beneficiary-data
      (begin
        (asserts! (get emergency-access beneficiary-data) ERR-EMERGENCY-ONLY)
        (match (map-get? worker-balances { worker: worker })
          worker-balance
          (let ((transfer-amount (/ (* (get balance worker-balance) (get percentage beneficiary-data)) u100)))
            (try! (as-contract (stx-transfer? transfer-amount tx-sender beneficiary)))
            (map-set worker-balances
              { worker: worker }
              { balance: (- (get balance worker-balance) transfer-amount) }
            )
            (ok transfer-amount)
          )
          ERR-NOT-REGISTERED
        )
      )
      ERR-BENEFICIARY-NOT-FOUND
    )
  )
)

;; Read-only functions

;; Get worker information
(define-read-only (get-worker-info (worker principal))
  (map-get? workers { worker: worker })
)

;; Get worker balance
(define-read-only (get-balance (worker principal))
  (match (map-get? worker-balances { worker: worker })
    balance-data (get balance balance-data)
    u0
  )
)

;; Get payment history by record ID
(define-read-only (get-payment-record (record-id uint))
  (map-get? payment-records { record-id: record-id })
)

;; Get employer information
(define-read-only (get-employer-info (employer principal))
  (map-get? employers { employer: employer })
)

;; Get beneficiary information
(define-read-only (get-beneficiary-info (worker principal) (beneficiary principal))
  (map-get? beneficiaries { worker: worker, beneficiary: beneficiary })
)

;; Get transfer request information
(define-read-only (get-transfer-request (request-id uint))
  (map-get? transfer-requests { request-id: request-id })
)

;; Calculate total earnings for a worker
(define-read-only (calculate-total-earnings (worker principal))
  (match (map-get? workers { worker: worker })
    worker-data (get total-earned worker-data)
    u0
  )
)

;; Get statistics
(define-read-only (get-platform-stats)
  {
    total-workers: (var-get total-workers),
    total-employers: (var-get total-employers),
    next-payment-id: (var-get next-payment-id),
    next-transfer-id: (var-get next-transfer-id)
  }
)

;; Check if worker is verified
(define-read-only (is-worker-verified (worker principal))
  (match (map-get? workers { worker: worker })
    worker-data (get verified worker-data)
    false
  )
)

;; Get contract version
(define-read-only (get-contract-version)
  "MigrantFi v1.0.0"
)
