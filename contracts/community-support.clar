;; Community Support Smart Contract
;; Coordinates peer support networks and financial mentorship programs for borrowers
;; Manages group lending dynamics and mutual accountability systems
;; Handles community savings programs and financial literacy initiatives
;; Provides economic development impact tracking and community prosperity measurement

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-MEMBER-NOT-FOUND (err u201))
(define-constant ERR-PROGRAM-NOT-FOUND (err u202))
(define-constant ERR-ALREADY-ENROLLED (err u203))
(define-constant ERR-INSUFFICIENT-SAVINGS (err u204))
(define-constant ERR-INVALID-CONTRIBUTION (err u205))
(define-constant ERR-MENTOR-NOT-QUALIFIED (err u206))
(define-constant ERR-PROGRAM-FULL (err u207))
(define-constant ERR-CONTENT-NOT-FOUND (err u208))
(define-constant ERR-INVALID-RATING (err u209))
(define-constant ERR-NETWORK-FULL (err u210))

;; Minimum savings contribution
(define-constant MIN-SAVINGS-CONTRIBUTION u50000)
;; Maximum network size
(define-constant MAX-NETWORK-SIZE u100)
;; Mentor qualification threshold
(define-constant MENTOR-CREDIT-THRESHOLD u750)
;; Maximum program capacity
(define-constant MAX-PROGRAM-CAPACITY u50)
;; Community impact measurement period
(define-constant IMPACT-PERIOD u52560) ;; ~1 year in blocks

;; Data Variables
(define-data-var member-id-counter uint u0)
(define-data-var program-id-counter uint u0)
(define-data-var content-id-counter uint u0)
(define-data-var total-community-savings uint u0)
(define-data-var total-members uint u0)
(define-data-var total-mentorship-hours uint u0)

;; Data Maps
;; Community member profiles
(define-map community-members
  { member-id: uint }
  {
    member-address: principal,
    join-date: uint,
    reputation-score: uint,
    contributions: uint,
    mentorship-given: uint,
    mentorship-received: uint,
    savings-balance: uint,
    education-level: uint,
    active: bool,
    specialization: (string-ascii 100)
  }
)

;; Member address to ID mapping
(define-map member-address-to-id
  { address: principal }
  { member-id: uint }
)

;; Peer support networks
(define-map support-networks
  { network-id: uint }
  {
    coordinator: principal,
    members: (list 100 principal),
    focus-area: (string-ascii 100),
    created-date: uint,
    total-sessions: uint,
    success-rate: uint,
    active: bool
  }
)

;; Mentorship programs
(define-map mentorship-programs
  { program-id: uint }
  {
    mentor: principal,
    program-name: (string-ascii 100),
    description: (string-ascii 500),
    capacity: uint,
    enrolled: uint,
    duration: uint,
    created-date: uint,
    completion-rate: uint,
    rating: uint,
    active: bool
  }
)

;; Program enrollments
(define-map program-enrollments
  { program-id: uint, participant: principal }
  {
    enrollment-date: uint,
    progress: uint,
    completed: bool,
    rating: uint,
    certificate-issued: bool
  }
)

;; Community savings pools
(define-map savings-pools
  { pool-id: uint }
  {
    pool-name: (string-ascii 100),
    purpose: (string-ascii 200),
    target-amount: uint,
    current-amount: uint,
    contributors: (list 50 principal),
    created-date: uint,
    maturity-date: uint,
    interest-rate: uint,
    active: bool
  }
)

;; Individual savings contributions
(define-map savings-contributions
  { contributor: principal, pool-id: uint }
  {
    amount: uint,
    contribution-date: uint,
    interest-earned: uint,
    withdrawn: bool
  }
)

;; Financial literacy content
(define-map educational-content
  { content-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    creator: principal,
    difficulty-level: uint,
    completion-count: uint,
    rating: uint,
    created-date: uint,
    active: bool
  }
)

;; Learning progress tracking
(define-map learning-progress
  { learner: principal, content-id: uint }
  {
    start-date: uint,
    completion-date: (optional uint),
    progress-percentage: uint,
    quiz-scores: (list 10 uint),
    certificate-earned: bool
  }
)

;; Community impact metrics
(define-map impact-metrics
  { measurement-period: uint }
  {
    period-start: uint,
    period-end: uint,
    new-members: uint,
    loans-facilitated: uint,
    total-savings: uint,
    education-completions: uint,
    mentorship-matches: uint,
    community-prosperity-score: uint
  }
)

;; Group dynamics tracking
(define-map group-dynamics
  { group-id: uint }
  {
    cohesion-score: uint,
    conflict-resolution-count: uint,
    collaborative-projects: uint,
    peer-ratings: (list 20 uint),
    leadership-rotation: bool,
    meeting-frequency: uint
  }
)

;; Public Functions

;; Join community network
(define-public (join-community-network (specialization (string-ascii 100)))
  (let (
    (new-member-id (+ (var-get member-id-counter) u1))
    (member-address tx-sender)
  )
    ;; Check if member already exists
    (asserts! (is-none (map-get? member-address-to-id { address: member-address })) ERR-ALREADY-ENROLLED)
    
    ;; Create member profile
    (map-set community-members
      { member-id: new-member-id }
      {
        member-address: member-address,
        join-date: stacks-block-height,
        reputation-score: u500,
        contributions: u0,
        mentorship-given: u0,
        mentorship-received: u0,
        savings-balance: u0,
        education-level: u0,
        active: true,
        specialization: specialization
      }
    )
    
    ;; Create address mapping
    (map-set member-address-to-id
      { address: member-address }
      { member-id: new-member-id }
    )
    
    ;; Update counters
    (var-set member-id-counter new-member-id)
    (var-set total-members (+ (var-get total-members) u1))
    
    (ok new-member-id)
  )
)

;; Create peer support network
(define-public (create-support-network (focus-area (string-ascii 100)))
  (let (
    (coordinator tx-sender)
    (network-id (+ (var-get member-id-counter) u1))
  )
    ;; Verify coordinator is community member
    (asserts! (is-some (map-get? member-address-to-id { address: coordinator })) ERR-MEMBER-NOT-FOUND)
    
    ;; Create support network
    (map-set support-networks
      { network-id: network-id }
      {
        coordinator: coordinator,
        members: (list coordinator),
        focus-area: focus-area,
        created-date: stacks-block-height,
        total-sessions: u0,
        success-rate: u0,
        active: true
      }
    )
    
    (ok network-id)
  )
)

;; Join support network
(define-public (join-support-network (network-id uint))
  (let (
    (member tx-sender)
    (network-data (unwrap! (map-get? support-networks { network-id: network-id }) ERR-PROGRAM-NOT-FOUND))
  )
    ;; Verify member exists and network is active
    (asserts! (is-some (map-get? member-address-to-id { address: member })) ERR-MEMBER-NOT-FOUND)
    (asserts! (get active network-data) ERR-PROGRAM-NOT-FOUND)
    
    ;; Check network capacity
    (asserts! (< (len (get members network-data)) MAX-NETWORK-SIZE) ERR-NETWORK-FULL)
    
    ;; Add member to network
    (map-set support-networks
      { network-id: network-id }
      (merge network-data { 
        members: (unwrap! (as-max-len? (append (get members network-data) member) u100) ERR-NETWORK-FULL)
      })
    )
    
    (ok true)
  )
)

;; Create mentorship program
(define-public (create-mentorship-program (program-name (string-ascii 100)) (description (string-ascii 500)) (capacity uint) (duration uint))
  (let (
    (mentor tx-sender)
    (new-program-id (+ (var-get program-id-counter) u1))
    (member-data (get-member-by-address mentor))
  )
    ;; Verify mentor qualifications
    (asserts! (is-some member-data) ERR-MEMBER-NOT-FOUND)
    (let ((member-info (unwrap! member-data ERR-MEMBER-NOT-FOUND)))
      (asserts! (>= (get reputation-score member-info) MENTOR-CREDIT-THRESHOLD) ERR-MENTOR-NOT-QUALIFIED)
    )
    
    ;; Create mentorship program
    (map-set mentorship-programs
      { program-id: new-program-id }
      {
        mentor: mentor,
        program-name: program-name,
        description: description,
        capacity: capacity,
        enrolled: u0,
        duration: duration,
        created-date: stacks-block-height,
        completion-rate: u0,
        rating: u0,
        active: true
      }
    )
    
    ;; Update counter
    (var-set program-id-counter new-program-id)
    
    (ok new-program-id)
  )
)

;; Enroll in mentorship program
(define-public (enroll-in-program (program-id uint))
  (let (
    (participant tx-sender)
    (program-data (unwrap! (map-get? mentorship-programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND))
  )
    ;; Verify participant is community member
    (asserts! (is-some (map-get? member-address-to-id { address: participant })) ERR-MEMBER-NOT-FOUND)
    
    ;; Check program availability
    (asserts! (get active program-data) ERR-PROGRAM-NOT-FOUND)
    (asserts! (< (get enrolled program-data) (get capacity program-data)) ERR-PROGRAM-FULL)
    
    ;; Check if already enrolled
    (asserts! (is-none (map-get? program-enrollments { program-id: program-id, participant: participant })) ERR-ALREADY-ENROLLED)
    
    ;; Create enrollment record
    (map-set program-enrollments
      { program-id: program-id, participant: participant }
      {
        enrollment-date: stacks-block-height,
        progress: u0,
        completed: false,
        rating: u0,
        certificate-issued: false
      }
    )
    
    ;; Update program enrollment count
    (map-set mentorship-programs
      { program-id: program-id }
      (merge program-data { enrolled: (+ (get enrolled program-data) u1) })
    )
    
    (ok true)
  )
)

;; Contribute to community savings pool
(define-public (contribute-to-savings (pool-id uint) (amount uint))
  (let (
    (contributor tx-sender)
    (pool-data (unwrap! (map-get? savings-pools { pool-id: pool-id }) ERR-PROGRAM-NOT-FOUND))
  )
    ;; Verify minimum contribution
    (asserts! (>= amount MIN-SAVINGS-CONTRIBUTION) ERR-INVALID-CONTRIBUTION)
    
    ;; Verify pool is active
    (asserts! (get active pool-data) ERR-PROGRAM-NOT-FOUND)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount contributor (as-contract tx-sender)))
    
    ;; Record contribution
    (map-set savings-contributions
      { contributor: contributor, pool-id: pool-id }
      {
        amount: amount,
        contribution-date: stacks-block-height,
        interest-earned: u0,
        withdrawn: false
      }
    )
    
    ;; Update pool totals
    (map-set savings-pools
      { pool-id: pool-id }
      (merge pool-data { 
        current-amount: (+ (get current-amount pool-data) amount),
        contributors: (unwrap! (as-max-len? (append (get contributors pool-data) contributor) u50) ERR-NETWORK-FULL)
      })
    )
    
    ;; Update platform total
    (var-set total-community-savings (+ (var-get total-community-savings) amount))
    
    ;; Update member savings balance
    (unwrap-panic (update-member-savings contributor amount))
    
    (ok true)
  )
)

;; Access educational content
(define-public (start-learning (content-id uint))
  (let (
    (learner tx-sender)
    (content-data (unwrap! (map-get? educational-content { content-id: content-id }) ERR-CONTENT-NOT-FOUND))
  )
    ;; Verify learner is community member
    (asserts! (is-some (map-get? member-address-to-id { address: learner })) ERR-MEMBER-NOT-FOUND)
    
    ;; Check if content is active
    (asserts! (get active content-data) ERR-CONTENT-NOT-FOUND)
    
    ;; Create learning progress record
    (map-set learning-progress
      { learner: learner, content-id: content-id }
      {
        start-date: stacks-block-height,
        completion-date: none,
        progress-percentage: u0,
        quiz-scores: (list),
        certificate-earned: false
      }
    )
    
    (ok true)
  )
)

;; Complete educational module
(define-public (complete-learning (content-id uint) (final-score uint))
  (let (
    (learner tx-sender)
    (progress-data (unwrap! (map-get? learning-progress { learner: learner, content-id: content-id }) ERR-CONTENT-NOT-FOUND))
    (content-data (unwrap! (map-get? educational-content { content-id: content-id }) ERR-CONTENT-NOT-FOUND))
  )
    ;; Update learning progress
    (map-set learning-progress
      { learner: learner, content-id: content-id }
      (merge progress-data {
        completion-date: (some stacks-block-height),
        progress-percentage: u100,
        certificate-earned: (>= final-score u80)
      })
    )
    
    ;; Update content completion count
    (map-set educational-content
      { content-id: content-id }
      (merge content-data { completion-count: (+ (get completion-count content-data) u1) })
    )
    
    ;; Update member education level
    (unwrap-panic (update-member-education learner))
    
    (ok true)
  )
)

;; Rate mentorship program
(define-public (rate-program (program-id uint) (rating uint))
  (let (
    (participant tx-sender)
    (enrollment-data (unwrap! (map-get? program-enrollments { program-id: program-id, participant: participant }) ERR-PROGRAM-NOT-FOUND))
    (program-data (unwrap! (map-get? mentorship-programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND))
  )
    ;; Validate rating
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-RATING)
    
    ;; Update enrollment rating
    (map-set program-enrollments
      { program-id: program-id, participant: participant }
      (merge enrollment-data { rating: rating })
    )
    
    ;; Update program average rating (simplified calculation)
    (map-set mentorship-programs
      { program-id: program-id }
      (merge program-data { rating: rating }) ;; Simplified - would calculate average
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get community member details
(define-read-only (get-member (member-id uint))
  (map-get? community-members { member-id: member-id })
)

;; Get member by address
(define-read-only (get-member-by-address (address principal))
  (match (map-get? member-address-to-id { address: address })
    member-id-data (map-get? community-members { member-id: (get member-id member-id-data) })
    none
  )
)

;; Get support network details
(define-read-only (get-support-network (network-id uint))
  (map-get? support-networks { network-id: network-id })
)

;; Get mentorship program details
(define-read-only (get-mentorship-program (program-id uint))
  (map-get? mentorship-programs { program-id: program-id })
)

;; Get savings pool details
(define-read-only (get-savings-pool (pool-id uint))
  (map-get? savings-pools { pool-id: pool-id })
)

;; Get community statistics
(define-read-only (get-community-stats)
  {
    total-members: (var-get total-members),
    total-savings: (var-get total-community-savings),
    total-mentorship-hours: (var-get total-mentorship-hours),
    active-programs: (var-get program-id-counter)
  }
)

;; Get impact metrics
(define-read-only (get-impact-metrics (period uint))
  (map-get? impact-metrics { measurement-period: period })
)

;; Private functions

;; Update member savings balance
(define-private (update-member-savings (member principal) (amount uint))
  (let (
    (member-id-data (unwrap! (map-get? member-address-to-id { address: member }) (err u0)))
    (member-data (unwrap! (map-get? community-members { member-id: (get member-id member-id-data) }) (err u0)))
  )
    (map-set community-members
      { member-id: (get member-id member-id-data) }
      (merge member-data { 
        savings-balance: (+ (get savings-balance member-data) amount),
        contributions: (+ (get contributions member-data) u1)
      })
    )
    (ok true)
  )
)

;; Update member education level
(define-private (update-member-education (member principal))
  (let (
    (member-id-data (unwrap! (map-get? member-address-to-id { address: member }) (err u0)))
    (member-data (unwrap! (map-get? community-members { member-id: (get member-id member-id-data) }) (err u0)))
  )
    (map-set community-members
      { member-id: (get member-id member-id-data) }
      (merge member-data { 
        education-level: (+ (get education-level member-data) u1),
        reputation-score: (if (> (+ (get reputation-score member-data) u25) u1000) u1000 (+ (get reputation-score member-data) u25))
      })
    )
    (ok true)
  )
)

;; Calculate community prosperity score
(define-private (calculate-prosperity-score (period-data (tuple (new-members uint) (loans-facilitated uint) (total-savings uint) (education-completions uint) (mentorship-matches uint))))
  (let (
    (member-score (* (get new-members period-data) u10))
    (loan-score (* (get loans-facilitated period-data) u15))
    (savings-score (/ (get total-savings period-data) u1000))
    (education-score (* (get education-completions period-data) u20))
    (mentorship-score (* (get mentorship-matches period-data) u25))
  )
    (+ member-score loan-score savings-score education-score mentorship-score)
  )
)


