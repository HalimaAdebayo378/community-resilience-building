;; Resilience Building Coordinator
;; Manages community resilience assessment, disaster preparedness, and social cohesion

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u500))
(define-constant err-not-found (err u501))
(define-constant err-unauthorized (err u502))
(define-constant err-invalid-input (err u503))

;; Data Variables
(define-data-var assessment-counter uint u0)
(define-data-var program-counter uint u0)
(define-data-var initiative-counter uint u0)

;; Data Maps

;; Community assessments
(define-map assessments
  uint
  {
    community: (string-ascii 100),
    assessor: principal,
    resilience-score: uint,
    vulnerabilities: (string-ascii 200),
    strengths: (string-ascii 200),
    assessment-date: uint
  }
)

;; Capacity building programs
(define-map programs
  uint
  {
    name: (string-ascii 100),
    focus-area: (string-ascii 50),
    coordinator: principal,
    participants: uint,
    max-capacity: uint,
    duration-weeks: uint,
    active: bool,
    created-at: uint
  }
)

;; Program participants
(define-map program-enrollment
  { program-id: uint, participant: principal }
  {
    enrolled-at: uint,
    progress: uint,
    completed: bool,
    skills-gained: (string-ascii 150)
  }
)

;; Disaster preparedness plans
(define-map preparedness-plans
  uint
  {
    community: (string-ascii 100),
    coordinator: principal,
    risk-type: (string-ascii 50),
    response-strategy: (string-ascii 200),
    resources-needed: (string-ascii 150),
    drill-scheduled: bool,
    last-updated: uint
  }
)

;; Social cohesion initiatives
(define-map initiatives
  uint
  {
    name: (string-ascii 100),
    organizer: principal,
    description: (string-ascii 200),
    participants: uint,
    meetings-held: uint,
    impact-score: uint,
    active: bool,
    created-at: uint
  }
)

;; Initiative participants
(define-map initiative-members
  { initiative-id: uint, member: principal }
  {
    joined-at: uint,
    contributions: uint,
    leadership-role: bool
  }
)

;; Community connections
(define-map connections
  { member-one: principal, member-two: principal }
  {
    connected-at: uint,
    strength: uint,
    collaboration-count: uint
  }
)

;; Adaptive capacity tracker
(define-map capacity-metrics
  principal
  {
    programs-completed: uint,
    skills-acquired: uint,
    community-score: uint,
    leadership-experience: uint,
    emergency-response-ready: bool
  }
)

;; Read-only functions

(define-read-only (get-assessment (assessment-id uint))
  (map-get? assessments assessment-id)
)

(define-read-only (get-program (program-id uint))
  (map-get? programs program-id)
)

(define-read-only (get-initiative (initiative-id uint))
  (map-get? initiatives initiative-id)
)

(define-read-only (get-capacity-metrics (member principal))
  (map-get? capacity-metrics member)
)

(define-read-only (get-connection-strength (member-one principal) (member-two principal))
  (match (map-get? connections { member-one: member-one, member-two: member-two })
    connection (some (get strength connection))
    none
  )
)

;; Public functions

;; Conduct resilience assessment
(define-public (conduct-assessment
  (community (string-ascii 100))
  (resilience-score uint)
  (vulnerabilities (string-ascii 200))
  (strengths (string-ascii 200))
)
  (let
    (
      (assessment-id (+ (var-get assessment-counter) u1))
    )
    (asserts! (<= resilience-score u100) err-invalid-input)
    (var-set assessment-counter assessment-id)
    (ok (map-set assessments assessment-id
      {
        community: community,
        assessor: tx-sender,
        resilience-score: resilience-score,
        vulnerabilities: vulnerabilities,
        strengths: strengths,
        assessment-date: stacks-block-height
      }
    ))
  )
)

;; Create capacity building program
(define-public (create-program
  (name (string-ascii 100))
  (focus-area (string-ascii 50))
  (max-capacity uint)
  (duration-weeks uint)
)
  (let
    (
      (program-id (+ (var-get program-counter) u1))
    )
    (asserts! (> max-capacity u0) err-invalid-input)
    (var-set program-counter program-id)
    (ok (map-set programs program-id
      {
        name: name,
        focus-area: focus-area,
        coordinator: tx-sender,
        participants: u0,
        max-capacity: max-capacity,
        duration-weeks: duration-weeks,
        active: true,
        created-at: stacks-block-height
      }
    ))
  )
)

;; Enroll in program
(define-public (enroll-program (program-id uint))
  (let
    (
      (program (unwrap! (map-get? programs program-id) err-not-found))
    )
    (asserts! (< (get participants program) (get max-capacity program)) err-invalid-input)
    (map-set program-enrollment
      { program-id: program-id, participant: tx-sender }
      {
        enrolled-at: stacks-block-height,
        progress: u0,
        completed: false,
        skills-gained: ""
      }
    )
    (ok (map-set programs program-id
      (merge program { participants: (+ (get participants program) u1) })
    ))
  )
)

;; Complete program
(define-public (complete-program (program-id uint) (skills-gained (string-ascii 150)))
  (let
    (
      (enrollment (unwrap! (map-get? program-enrollment { program-id: program-id, participant: tx-sender }) err-not-found))
      (metrics (default-to
        { programs-completed: u0, skills-acquired: u0, community-score: u50, leadership-experience: u0, emergency-response-ready: false }
        (map-get? capacity-metrics tx-sender)
      ))
    )
    (map-set program-enrollment
      { program-id: program-id, participant: tx-sender }
      (merge enrollment { completed: true, progress: u100, skills-gained: skills-gained })
    )
    (ok (map-set capacity-metrics tx-sender
      (merge metrics { 
        programs-completed: (+ (get programs-completed metrics) u1),
        skills-acquired: (+ (get skills-acquired metrics) u1)
      })
    ))
  )
)

;; Create disaster preparedness plan
(define-public (create-preparedness-plan
  (community (string-ascii 100))
  (risk-type (string-ascii 50))
  (response-strategy (string-ascii 200))
  (resources-needed (string-ascii 150))
)
  (let
    (
      (plan-id (+ (var-get assessment-counter) u1))
    )
    (ok (map-set preparedness-plans plan-id
      {
        community: community,
        coordinator: tx-sender,
        risk-type: risk-type,
        response-strategy: response-strategy,
        resources-needed: resources-needed,
        drill-scheduled: false,
        last-updated: stacks-block-height
      }
    ))
  )
)

;; Create social cohesion initiative
(define-public (create-initiative
  (name (string-ascii 100))
  (description (string-ascii 200))
)
  (let
    (
      (initiative-id (+ (var-get initiative-counter) u1))
    )
    (var-set initiative-counter initiative-id)
    (ok (map-set initiatives initiative-id
      {
        name: name,
        organizer: tx-sender,
        description: description,
        participants: u0,
        meetings-held: u0,
        impact-score: u0,
        active: true,
        created-at: stacks-block-height
      }
    ))
  )
)

;; Join initiative
(define-public (join-initiative (initiative-id uint))
  (let
    (
      (initiative (unwrap! (map-get? initiatives initiative-id) err-not-found))
    )
    (map-set initiative-members
      { initiative-id: initiative-id, member: tx-sender }
      {
        joined-at: stacks-block-height,
        contributions: u0,
        leadership-role: false
      }
    )
    (ok (map-set initiatives initiative-id
      (merge initiative { participants: (+ (get participants initiative) u1) })
    ))
  )
)

;; Record community connection
(define-public (record-connection (other-member principal))
  (begin
    (asserts! (not (is-eq tx-sender other-member)) err-invalid-input)
    (ok (map-set connections
      { member-one: tx-sender, member-two: other-member }
      {
        connected-at: stacks-block-height,
        strength: u1,
        collaboration-count: u0
      }
    ))
  )
)

;; Strengthen connection
(define-public (strengthen-connection (other-member principal))
  (let
    (
      (connection (unwrap! (map-get? connections { member-one: tx-sender, member-two: other-member }) err-not-found))
    )
    (ok (map-set connections
      { member-one: tx-sender, member-two: other-member }
      (merge connection { 
        strength: (+ (get strength connection) u1),
        collaboration-count: (+ (get collaboration-count connection) u1)
      })
    ))
  )
)

;; Update initiative impact
(define-public (update-impact (initiative-id uint) (impact-score uint))
  (let
    (
      (initiative (unwrap! (map-get? initiatives initiative-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get organizer initiative)) err-unauthorized)
    (asserts! (<= impact-score u100) err-invalid-input)
    (ok (map-set initiatives initiative-id
      (merge initiative { impact-score: impact-score, meetings-held: (+ (get meetings-held initiative) u1) })
    ))
  )
)
