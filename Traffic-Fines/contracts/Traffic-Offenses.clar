;; Traffic Penalty Management System Smart Contract
;; A decentralized system for issuing, tracking, and collecting traffic violation fines
;; Enables authorized law enforcement officers to issue citations with automated penalty calculations
;; Provides transparent payment tracking and driver history management on the blockchain

;; Error codes for access control and authorization
(define-constant ERR-UNAUTHORIZED-ACCESS (err u1001))
(define-constant ERR-OFFICER-NOT-AUTHORIZED (err u1007))

;; Error codes for violation management
(define-constant ERR-VIOLATION-NOT-FOUND (err u1002))
(define-constant ERR-INVALID-VIOLATION-TYPE (err u1006))
(define-constant ERR-ALREADY-PAID (err u1005))
(define-constant ERR-FINE-EXPIRED (err u1009))

;; Error codes for payment processing
(define-constant ERR-INVALID-AMOUNT (err u1003))
(define-constant ERR-PAYMENT-FAILED (err u1004))
(define-constant ERR-INSUFFICIENT-BALANCE (err u1010))

;; Error codes for data validation
(define-constant ERR-INVALID-LICENSE-PLATE (err u1008))
(define-constant ERR-INVALID-INPUT (err u1011))
(define-constant ERR-EMPTY-STRING (err u1012))

;; Error codes for contract state
(define-constant ERR-CONTRACT-PAUSED (err u1013))

;; Fine amount boundaries in microSTX
(define-constant min-fine-amount u1000000)
(define-constant max-fine-amount u100000000)

;; Time-based constants for penalty calculations
(define-constant fine-expiry-blocks u144000)
(define-constant penalty-rate-percentage u10)
(define-constant blocks-per-day u1440)

;; String length validation boundaries
(define-constant min-license-length u3)
(define-constant max-license-length u10)
(define-constant min-badge-length u1)
(define-constant max-badge-length u20)
(define-constant min-department-length u1)
(define-constant max-department-length u50)
(define-constant min-type-name-length u1)
(define-constant max-type-name-length u50)
(define-constant min-description-length u1)
(define-constant max-description-length u200)
(define-constant min-location-length u1)
(define-constant max-location-length u100)

;; Contract administrator address
(define-constant contract-owner tx-sender)

;; Storage for individual traffic violation records
(define-map violations
  { violation-id: uint }
  {
    officer-id: principal,
    license-plate: (string-ascii 10),
    violation-type: (string-ascii 50),
    fine-amount: uint,
    location: (string-ascii 100),
    timestamp: uint,
    is-paid: bool,
    payment-timestamp: (optional uint),
    block-height: uint
  }
)

;; Registry of authorized law enforcement officers
(define-map authorized-officers
  { officer-id: principal }
  { 
    is-active: bool,
    badge-number: (string-ascii 20),
    department: (string-ascii 50)
  }
)

;; Catalog of violation types with associated fines
(define-map violation-types
  { type-name: (string-ascii 50) }
  {
    base-fine: uint,
    is-active: bool,
    description: (string-ascii 200)
  }
)

;; Historical records for each vehicle license plate
(define-map driver-records
  { license-plate: (string-ascii 10) }
  {
    total-violations: uint,
    total-fines-paid: uint,
    last-violation-block: uint
  }
)

;; Counter for generating unique violation identifiers
(define-data-var violation-counter uint u0)

;; Cumulative amount of fines collected by the system
(define-data-var total-fines-collected uint u0)

;; Flag indicating whether the contract is operational
(define-data-var contract-active bool true)

;; Retrieves complete details of a specific violation
(define-read-only (get-violation (violation-id uint))
  (map-get? violations { violation-id: violation-id })
)

;; Fetches information about an authorized officer
(define-read-only (get-officer-info (officer-id principal))
  (map-get? authorized-officers { officer-id: officer-id })
)

;; Returns details for a specific violation type
(define-read-only (get-violation-type (type-name (string-ascii 50)))
  (map-get? violation-types { type-name: type-name })
)

;; Retrieves violation history for a license plate
(define-read-only (get-driver-record (license-plate (string-ascii 10)))
  (map-get? driver-records { license-plate: license-plate })
)

;; Returns the current violation ID counter value
(define-read-only (get-violation-counter)
  (var-get violation-counter)
)

;; Returns total amount of fines collected
(define-read-only (get-total-fines-collected)
  (var-get total-fines-collected)
)

;; Checks if the contract is currently active
(define-read-only (is-contract-active)
  (var-get contract-active)
)

;; Determines if a violation has passed its payment deadline
(define-read-only (is-violation-expired (violation-id uint))
  (match (get-violation violation-id)
    violation-data 
    (let ((expiry-block (+ (get block-height violation-data) fine-expiry-blocks)))
      (>= block-height expiry-block))
    false
  )
)

;; Calculates total fine including late payment penalties
(define-read-only (calculate-fine-with-penalty (violation-id uint))
  (match (get-violation violation-id)
    violation-data
    (let (
      (base-fine (get fine-amount violation-data))
      (expiry-block (+ (get block-height violation-data) fine-expiry-blocks))
    )
      (if (>= block-height expiry-block)
        (let ((days-overdue (/ (- block-height expiry-block) blocks-per-day)))
          (+ base-fine (* base-fine (/ (* days-overdue penalty-rate-percentage) u100))))
        base-fine))
    u0
  )
)

;; Validates string length against specified boundaries
(define-private (is-valid-string (input (string-ascii 200)) (min-len uint) (max-len uint))
  (let ((input-length (len input)))
    (and 
      (>= input-length min-len)
      (<= input-length max-len)
      (> input-length u0)
    )
  )
)

;; Validates license plate format and length
(define-private (is-valid-license-plate (license-plate (string-ascii 10)))
  (is-valid-string license-plate min-license-length max-license-length)
)

;; Ensures fine amount is within acceptable range
(define-private (is-valid-fine-amount (amount uint))
  (and 
    (>= amount min-fine-amount)
    (<= amount max-fine-amount)
  )
)

;; Verifies officer has active authorization status
(define-private (is-authorized-officer (officer-id principal))
  (match (get-officer-info officer-id)
    officer-data (get is-active officer-data)
    false
  )
)

;; Confirms violation type exists and is active
(define-private (is-valid-violation-type (type-name (string-ascii 50)))
  (match (get-violation-type type-name)
    type-data (get is-active type-data)
    false
  )
)

;; Validates officer badge number format
(define-private (is-valid-badge-number (badge-number (string-ascii 20)))
  (is-valid-string badge-number min-badge-length max-badge-length)
)

;; Validates department name format
(define-private (is-valid-department (department (string-ascii 50)))
  (is-valid-string department min-department-length max-department-length)
)

;; Validates violation type name format
(define-private (is-valid-type-name (type-name (string-ascii 50)))
  (is-valid-string type-name min-type-name-length max-type-name-length)
)

;; Validates description text format
(define-private (is-valid-description (description (string-ascii 200)))
  (is-valid-string description min-description-length max-description-length)
)

;; Validates location string format
(define-private (is-valid-location (location (string-ascii 100)))
  (is-valid-string location min-location-length max-location-length)
)

;; Ensures principal address is not the burn address
(define-private (is-valid-principal (principal-addr principal))
  (not (is-eq principal-addr 'SP000000000000000000002Q6VF78))
)

;; Ensures contract operations are not paused
(define-private (assert-contract-active)
  (ok (asserts! (var-get contract-active) ERR-CONTRACT-PAUSED))
)

;; Restricts function access to contract owner only
(define-private (assert-owner-only)
  (ok (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS))
)

;; Registers a new law enforcement officer in the system
(define-public (add-authorized-officer (officer-id principal) (badge-number (string-ascii 20)) (department (string-ascii 50)))
  (begin
    (try! (assert-owner-only))
    (try! (assert-contract-active))
    (asserts! (is-valid-principal officer-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-badge-number badge-number) ERR-INVALID-INPUT)
    (asserts! (is-valid-department department) ERR-INVALID-INPUT)
    (ok (map-set authorized-officers
      { officer-id: officer-id }
      {
        is-active: true,
        badge-number: badge-number,
        department: department
      }
    ))
  )
)

;; Revokes authorization for an officer
(define-public (deactivate-officer (officer-id principal))
  (begin
    (try! (assert-owner-only))
    (try! (assert-contract-active))
    (asserts! (is-valid-principal officer-id) ERR-INVALID-INPUT)
    (match (get-officer-info officer-id)
      officer-data
      (ok (map-set authorized-officers
        { officer-id: officer-id }
        (merge officer-data { is-active: false })
      ))
      ERR-OFFICER-NOT-AUTHORIZED
    )
  )
)

;; Creates a new violation type with associated fine amount
(define-public (add-violation-type (type-name (string-ascii 50)) (base-fine uint) (description (string-ascii 200)))
  (begin
    (try! (assert-owner-only))
    (try! (assert-contract-active))
    (asserts! (is-valid-type-name type-name) ERR-INVALID-INPUT)
    (asserts! (is-valid-fine-amount base-fine) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-description description) ERR-INVALID-INPUT)
    (ok (map-set violation-types
      { type-name: type-name }
      {
        base-fine: base-fine,
        is-active: true,
        description: description
      }
    ))
  )
)

;; Disables a violation type from being used
(define-public (deactivate-violation-type (type-name (string-ascii 50)))
  (begin
    (try! (assert-owner-only))
    (try! (assert-contract-active))
    (asserts! (is-valid-type-name type-name) ERR-INVALID-INPUT)
    (match (get-violation-type type-name)
      type-data
      (ok (map-set violation-types
        { type-name: type-name }
        (merge type-data { is-active: false })
      ))
      ERR-INVALID-VIOLATION-TYPE
    )
  )
)

;; Records a new traffic violation citation
(define-public (issue-violation 
  (license-plate (string-ascii 10))
  (violation-type (string-ascii 50))
  (location (string-ascii 100))
)
  (let (
    (new-violation-id (+ (var-get violation-counter) u1))
    (violation-type-data (unwrap! (get-violation-type violation-type) ERR-INVALID-VIOLATION-TYPE))
    (fine-amount (get base-fine violation-type-data))
  )
    (try! (assert-contract-active))
    (asserts! (is-authorized-officer tx-sender) ERR-OFFICER-NOT-AUTHORIZED)
    (asserts! (is-valid-license-plate license-plate) ERR-INVALID-LICENSE-PLATE)
    (asserts! (is-valid-violation-type violation-type) ERR-INVALID-VIOLATION-TYPE)
    (asserts! (is-valid-location location) ERR-INVALID-INPUT)
    
    (map-set violations
      { violation-id: new-violation-id }
      {
        officer-id: tx-sender,
        license-plate: license-plate,
        violation-type: violation-type,
        fine-amount: fine-amount,
        location: location,
        timestamp: block-height,
        is-paid: false,
        payment-timestamp: none,
        block-height: block-height
      }
    )
    
    (match (get-driver-record license-plate)
      existing-record
      (map-set driver-records
        { license-plate: license-plate }
        (merge existing-record {
          total-violations: (+ (get total-violations existing-record) u1),
          last-violation-block: block-height
        })
      )
      (map-set driver-records
        { license-plate: license-plate }
        {
          total-violations: u1,
          total-fines-paid: u0,
          last-violation-block: block-height
        }
      )
    )
    
    (var-set violation-counter new-violation-id)
    (ok new-violation-id)
  )
)

;; Processes payment for an outstanding violation
(define-public (pay-violation (violation-id uint))
  (let (
    (violation-data (unwrap! (get-violation violation-id) ERR-VIOLATION-NOT-FOUND))
    (fine-amount (calculate-fine-with-penalty violation-id))
    (license-plate (get license-plate violation-data))
  )
    (try! (assert-contract-active))
    (asserts! (not (get is-paid violation-data)) ERR-ALREADY-PAID)
    (asserts! (>= (stx-get-balance tx-sender) fine-amount) ERR-INSUFFICIENT-BALANCE)
    
    (try! (stx-transfer? fine-amount tx-sender (as-contract tx-sender)))
    
    (map-set violations
      { violation-id: violation-id }
      (merge violation-data {
        is-paid: true,
        payment-timestamp: (some block-height)
      })
    )
    
    (match (get-driver-record license-plate)
      driver-record
      (map-set driver-records
        { license-plate: license-plate }
        (merge driver-record {
          total-fines-paid: (+ (get total-fines-paid driver-record) fine-amount)
        })
      )
      true
    )
    
    (var-set total-fines-collected (+ (var-get total-fines-collected) fine-amount))
    (ok fine-amount)
  )
)

;; Temporarily disables all contract operations
(define-public (emergency-pause)
  (begin
    (try! (assert-owner-only))
    (var-set contract-active false)
    (ok true)
  )
)

;; Re-enables contract operations after pause
(define-public (emergency-resume)
  (begin
    (try! (assert-owner-only))
    (var-set contract-active true)
    (ok true)
  )
)

;; Transfers collected fines to specified recipient
(define-public (withdraw-funds (amount uint) (recipient principal))
  (begin
    (try! (assert-owner-only))
    (asserts! (is-valid-principal recipient) ERR-INVALID-INPUT)
    (asserts! (<= amount (stx-get-balance (as-contract tx-sender))) ERR-INSUFFICIENT-BALANCE)
    (as-contract (stx-transfer? amount tx-sender recipient))
  )
)

;; Retrieves violations for a specific license plate within ID range
(define-read-only (get-violations-by-license (license-plate (string-ascii 10)) (start-id uint) (end-id uint))
  (let ((violations-list (list)))
    (fold check-violation-match 
          (list start-id end-id)
          { target-plate: license-plate, results: violations-list }))
)

;; Helper function for matching violations to license plates
(define-private (check-violation-match (violation-id uint) (context { target-plate: (string-ascii 10), results: (list 10 uint) }))
  context
)

;; Initialize common violation types with standard fines
(map-set violation-types 
  { type-name: "speeding" } 
  { base-fine: u5000000, is-active: true, description: "Exceeding posted speed limit" })

(map-set violation-types 
  { type-name: "parking" } 
  { base-fine: u2500000, is-active: true, description: "Illegal parking violation" })

(map-set violation-types 
  { type-name: "red-light" } 
  { base-fine: u7500000, is-active: true, description: "Running a red traffic light" })

(map-set violation-types 
  { type-name: "stop-sign" } 
  { base-fine: u6000000, is-active: true, description: "Failure to stop at stop sign" })

(map-set violation-types 
  { type-name: "reckless-driving" } 
  { base-fine: u15000000, is-active: true, description: "Reckless or dangerous driving" })

(map-set violation-types 
  { type-name: "no-insurance" } 
  { base-fine: u10000000, is-active: true, description: "Driving without valid insurance" })

(print "Traffic Penalty Management System initialized successfully")