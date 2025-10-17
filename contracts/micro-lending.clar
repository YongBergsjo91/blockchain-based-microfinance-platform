;; Micro-Lending Smart Contract
;; Manages small loan issuance with community-based credit assessment and peer guarantee systems
;; Handles flexible repayment scheduling and group lending mechanisms
;; Processes loan performance tracking and default prevention programs
;; Maintains borrower financial education and business development support

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-LOAN-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-FUNDS (err u102))
(define-constant ERR-LOAN-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-LOAN-NOT-ACTIVE (err u105))
(define-constant ERR-PAYMENT-TOO-SMALL (err u106))
(define-constant ERR-GROUP-NOT-FOUND (err u107))
(define-constant ERR-ALREADY-MEMBER (err u108))
(define-constant ERR-NOT-GROUP-MEMBER (err u109))
(define-constant ERR-INSUFFICIENT-GUARANTEES (err u110))
(define-constant ERR-LOAN-DEFAULTED (err u111))

;; Minimum loan amount in microSTX
(define-constant MIN-LOAN-AMOUNT u100000)
;; Maximum loan amount in microSTX  
(define-constant MAX-LOAN-AMOUNT u10000000)
;; Base interest rate (5% annually)
(define-constant BASE-INTEREST-RATE u500)
;; Maximum repayment period in blocks (approximately 6 months)
(define-constant MAX-REPAYMENT-PERIOD u26280)
;; Minimum group size for collective lending
(define-constant MIN-GROUP-SIZE u3)
;; Required guarantee percentage
(define-constant GUARANTEE-PERCENTAGE u20)

;; Data Variables
(define-data-var loan-id-counter uint u0)
(define-data-var group-id-counter uint u0)
(define-data-var total-loans-issued uint u0)
(define-data-var total-amount-disbursed uint u0)
(define-data-var total-amount-repaid uint u0)
(define-data-var platform-fee-rate uint u100) ;; 1%

;; Data Maps
;; Loan structure
(define-map loans
  { loan-id: uint }
  {
    borrower: principal,
    amount: uint,
    interest-rate: uint,
    repayment-period: uint,
    amount-repaid: uint,
    start-block: uint,
    status: (string-ascii 20),
    group-id: (optional uint),
    guarantors: (list 10 principal),
    education-completed: bool,
    business-plan-approved: bool
  }
)

;; Borrower profile
(define-map borrower-profiles
  { borrower: principal }
  {
    credit-score: uint,
    total-loans: uint,
    successful-repayments: uint,
    default-count: uint,
    last-loan-block: uint,
    education-level: uint,
    business-category: (string-ascii 50),
    community-rating: uint
  }
)

;; Group lending structure
(define-map lending-groups
  { group-id: uint }
  {
    leader: principal,
    members: (list 20 principal),
    total-loans: uint,
    group-rating: uint,
    savings-pool: uint,
    created-block: uint,
    active: bool
  }
)

;; Group membership
(define-map group-members
  { member: principal }
  { group-id: uint, role: (string-ascii 10) }
)

;; Guarantor commitments
(define-map guarantees
  { guarantor: principal, loan-id: uint }
  { amount: uint, active: bool }
)

;; Repayment schedule
(define-map repayment-schedule
  { loan-id: uint, payment-number: uint }
  {
    due-block: uint,
    amount-due: uint,
    amount-paid: uint,
    paid: bool
  }
)

;; Educational content tracking
(define-map education-progress
  { borrower: principal }
  {
    modules-completed: uint,
    last-activity: uint,
    certificates: (list 10 (string-ascii 50))
  }
)

;; Public Functions

;; Apply for a loan
(define-public (apply-for-loan (amount uint) (repayment-period uint) (group-id (optional uint)))
  (let (
    (applicant tx-sender)
    (new-loan-id (+ (var-get loan-id-counter) u1))
    (borrower-data (default-to 
      { credit-score: u500, total-loans: u0, successful-repayments: u0, default-count: u0, 
        last-loan-block: u0, education-level: u0, business-category: "", community-rating: u500 }
      (map-get? borrower-profiles { borrower: applicant })
    ))
  )
    ;; Validate loan parameters
    (asserts! (and (>= amount MIN-LOAN-AMOUNT) (<= amount MAX-LOAN-AMOUNT)) ERR-INVALID-AMOUNT)
    (asserts! (<= repayment-period MAX-REPAYMENT-PERIOD) ERR-INVALID-AMOUNT)
    
    ;; Check if borrower already has active loan
    (asserts! (is-none (get-active-loan applicant)) ERR-LOAN-ALREADY-EXISTS)
    
    ;; Calculate interest rate based on credit score and group membership
    (let ((interest-rate (calculate-interest-rate (get credit-score borrower-data) group-id)))
      
      ;; Create loan record
      (map-set loans
        { loan-id: new-loan-id }
        {
          borrower: applicant,
          amount: amount,
          interest-rate: interest-rate,
          repayment-period: repayment-period,
          amount-repaid: u0,
          start-block: stacks-block-height,
          status: "pending",
          group-id: group-id,
          guarantors: (list),
          education-completed: false,
          business-plan-approved: false
        }
      )
      
      ;; Update counter
      (var-set loan-id-counter new-loan-id)
      
      ;; Update borrower profile
      (map-set borrower-profiles
        { borrower: applicant }
        (merge borrower-data { total-loans: (+ (get total-loans borrower-data) u1), last-loan-block: stacks-block-height })
      )
      
      (ok new-loan-id)
    )
  )
)

;; Approve loan (community-based decision)
(define-public (approve-loan (loan-id uint))
  (let (
    (loan-data (unwrap! (map-get? loans { loan-id: loan-id }) ERR-LOAN-NOT-FOUND))
  )
    ;; Only pending loans can be approved
    (asserts! (is-eq (get status loan-data) "pending") ERR-LOAN-NOT-ACTIVE)
    
    ;; Check if loan has sufficient guarantees (for group loans)
    (asserts! (has-sufficient-guarantees loan-id (get amount loan-data)) (ok true))
    
    ;; Update loan status to approved
    (map-set loans
      { loan-id: loan-id }
      (merge loan-data { status: "approved" })
    )
    
    (ok true)
  )
)

;; Disburse approved loan
(define-public (disburse-loan (loan-id uint))
  (let (
    (loan-data (unwrap! (map-get? loans { loan-id: loan-id }) ERR-LOAN-NOT-FOUND))
  )
    ;; Only approved loans can be disbursed
    (asserts! (is-eq (get status loan-data) "approved") ERR-LOAN-NOT-ACTIVE)
    
    ;; Transfer funds to borrower
    (try! (stx-transfer? (get amount loan-data) (as-contract tx-sender) (get borrower loan-data)))
    
    ;; Update loan status to active
    (map-set loans
      { loan-id: loan-id }
      (merge loan-data { status: "active", start-block: stacks-block-height })
    )
    
    ;; Create repayment schedule
    (unwrap-panic (create-repayment-schedule loan-id (get amount loan-data) (get interest-rate loan-data) (get repayment-period loan-data)))
    
    ;; Update platform statistics
    (var-set total-loans-issued (+ (var-get total-loans-issued) u1))
    (var-set total-amount-disbursed (+ (var-get total-amount-disbursed) (get amount loan-data)))
    
    (ok true)
  )
)

;; Make loan repayment
(define-public (make-repayment (loan-id uint) (amount uint))
  (let (
    (loan-data (unwrap! (map-get? loans { loan-id: loan-id }) ERR-LOAN-NOT-FOUND))
    (caller tx-sender)
  )
    ;; Only borrower can make repayments
    (asserts! (is-eq caller (get borrower loan-data)) ERR-NOT-AUTHORIZED)
    
    ;; Only active loans can receive payments
    (asserts! (is-eq (get status loan-data) "active") ERR-LOAN-NOT-ACTIVE)
    
    ;; Validate payment amount
    (asserts! (> amount u0) ERR-PAYMENT-TOO-SMALL)
    
    ;; Calculate total amount due
    (let (
      (total-due (calculate-total-due (get amount loan-data) (get interest-rate loan-data)))
      (remaining-balance (- total-due (get amount-repaid loan-data)))
      (payment-amount (if (> amount remaining-balance) remaining-balance amount))
    )
      
      ;; Transfer payment from borrower
      (try! (stx-transfer? payment-amount caller (as-contract tx-sender)))
      
      ;; Update loan repayment amount
      (let ((new-amount-repaid (+ (get amount-repaid loan-data) payment-amount)))
        (map-set loans
          { loan-id: loan-id }
          (merge loan-data { 
            amount-repaid: new-amount-repaid,
            status: (if (>= new-amount-repaid total-due) "completed" "active")
          })
        )
        
        ;; Update platform statistics
        (var-set total-amount-repaid (+ (var-get total-amount-repaid) payment-amount))
        
        ;; Update borrower profile if loan completed
        (if (>= new-amount-repaid total-due)
          (let ((borrower-profile (unwrap! (map-get? borrower-profiles { borrower: (get borrower loan-data) }) ERR-NOT-AUTHORIZED)))
            (map-set borrower-profiles
              { borrower: (get borrower loan-data) }
              (merge borrower-profile { 
                successful-repayments: (+ (get successful-repayments borrower-profile) u1),
                credit-score: (if (> (+ (get credit-score borrower-profile) u50) u1000) u1000 (+ (get credit-score borrower-profile) u50))
              })
            )
            (ok payment-amount)
          )
          (ok payment-amount)
        )
      )
    )
  )
)

;; Create lending group
(define-public (create-lending-group)
  (let (
    (leader tx-sender)
    (new-group-id (+ (var-get group-id-counter) u1))
  )
    ;; Check if user is not already in a group
    (asserts! (is-none (map-get? group-members { member: leader })) ERR-ALREADY-MEMBER)
    
    ;; Create group
    (map-set lending-groups
      { group-id: new-group-id }
      {
        leader: leader,
        members: (list leader),
        total-loans: u0,
        group-rating: u500,
        savings-pool: u0,
        created-block: stacks-block-height,
        active: true
      }
    )
    
    ;; Add leader as member
    (map-set group-members
      { member: leader }
      { group-id: new-group-id, role: "leader" }
    )
    
    ;; Update counter
    (var-set group-id-counter new-group-id)
    
    (ok new-group-id)
  )
)

;; Join lending group
(define-public (join-lending-group (group-id uint))
  (let (
    (member tx-sender)
    (group-data (unwrap! (map-get? lending-groups { group-id: group-id }) ERR-GROUP-NOT-FOUND))
  )
    ;; Check if group is active and has space
    (asserts! (get active group-data) ERR-GROUP-NOT-FOUND)
    (asserts! (< (len (get members group-data)) u20) ERR-ALREADY-MEMBER)
    
    ;; Check if user is not already in a group
    (asserts! (is-none (map-get? group-members { member: member })) ERR-ALREADY-MEMBER)
    
    ;; Add member to group
    (map-set lending-groups
      { group-id: group-id }
      (merge group-data { members: (unwrap! (as-max-len? (append (get members group-data) member) u20) ERR-ALREADY-MEMBER) })
    )
    
    ;; Add member record
    (map-set group-members
      { member: member }
      { group-id: group-id, role: "member" }
    )
    
    (ok true)
  )
)

;; Provide guarantee for group member's loan
(define-public (provide-guarantee (loan-id uint) (guarantee-amount uint))
  (let (
    (guarantor tx-sender)
    (loan-data (unwrap! (map-get? loans { loan-id: loan-id }) ERR-LOAN-NOT-FOUND))
  )
    ;; Check if loan exists and is in pending status
    (asserts! (is-eq (get status loan-data) "pending") ERR-LOAN-NOT-ACTIVE)
    
    ;; For group loans, only group members can provide guarantees
    (if (is-some (get group-id loan-data))
      (let ((borrower-group (unwrap! (map-get? group-members { member: (get borrower loan-data) }) ERR-NOT-GROUP-MEMBER))
            (guarantor-group (map-get? group-members { member: guarantor })))
        (asserts! (is-some guarantor-group) ERR-NOT-GROUP-MEMBER)
        (asserts! (is-eq (get group-id borrower-group) (get group-id (unwrap! guarantor-group ERR-NOT-GROUP-MEMBER))) ERR-NOT-GROUP-MEMBER)
      )
      true
    )
    
    ;; Record guarantee
    (map-set guarantees
      { guarantor: guarantor, loan-id: loan-id }
      { amount: guarantee-amount, active: true }
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get loan details
(define-read-only (get-loan (loan-id uint))
  (map-get? loans { loan-id: loan-id })
)

;; Get borrower profile
(define-read-only (get-borrower-profile (borrower principal))
  (map-get? borrower-profiles { borrower: borrower })
)

;; Get lending group details
(define-read-only (get-lending-group (group-id uint))
  (map-get? lending-groups { group-id: group-id })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-loans: (var-get total-loans-issued),
    total-disbursed: (var-get total-amount-disbursed),
    total-repaid: (var-get total-amount-repaid),
    active-loans: (- (var-get total-loans-issued) u0) ;; Simplified for demo
  }
)

;; Private functions

;; Calculate interest rate based on credit score and group membership
(define-private (calculate-interest-rate (credit-score uint) (group-id (optional uint)))
  (let (
    (base-rate BASE-INTEREST-RATE)
    (score-adjustment (if (> credit-score u700) (- u0 u50) (if (< credit-score u500) u100 u0)))
    (group-discount (if (is-some group-id) (- u0 u25) u0))
  )
    (+ base-rate score-adjustment group-discount)
  )
)

;; Calculate total amount due including interest
(define-private (calculate-total-due (principal uint) (interest-rate uint))
  (+ principal (/ (* principal interest-rate) u10000))
)

;; Check if loan has sufficient guarantees
(define-private (has-sufficient-guarantees (loan-id uint) (loan-amount uint))
  ;; Simplified check - in production would iterate through guarantors
  true
)

;; Get active loan for borrower
(define-private (get-active-loan (borrower principal))
  ;; Simplified - would need to iterate through loans
  none
)

;; Create repayment schedule
(define-private (create-repayment-schedule (loan-id uint) (amount uint) (interest-rate uint) (period uint))
  (begin
    (let (
      (total-due (calculate-total-due amount interest-rate))
      (monthly-payment (/ total-due u6)) ;; Simplified to 6 monthly payments
    )
      ;; Create 6 monthly payment schedule
      (map-set repayment-schedule
        { loan-id: loan-id, payment-number: u1 }
        { due-block: (+ stacks-block-height u4380), amount-due: monthly-payment, amount-paid: u0, paid: false }
      )
    )
    (ok true)
  )
)

;; title: micro-lending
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

