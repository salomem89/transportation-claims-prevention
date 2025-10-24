;; Transportation Claims Prevention Platform
;; Manages training programs, process improvements, quality monitoring, and incident tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))

;; Incident severity levels
(define-constant severity-minor u1)
(define-constant severity-moderate u2)
(define-constant severity-major u3)
(define-constant severity-critical u4)

;; Data Variables
(define-data-var training-counter uint u0)
(define-data-var incident-counter uint u0)
(define-data-var improvement-counter uint u0)

;; Data Maps
(define-map training-programs
  { program-id: uint }
  {
    program-name: (string-ascii 100),
    description: (string-ascii 200),
    participants: uint,
    completion-rate: uint,
    created-by: principal,
    timestamp: uint
  }
)

(define-map participant-completions
  { participant: principal, program-id: uint }
  {
    completed: bool,
    completion-date: uint,
    score: uint
  }
)

(define-map process-improvements
  { improvement-id: uint }
  {
    area: (string-ascii 100),
    description: (string-ascii 200),
    status: (string-ascii 20),
    impact-score: uint,
    implemented-by: principal,
    timestamp: uint
  }
)

(define-map incident-reports
  { incident-id: uint }
  {
    incident-type: (string-ascii 50),
    severity: uint,
    description: (string-ascii 200),
    root-cause: (string-ascii 200),
    preventive-action: (string-ascii 200),
    reported-by: principal,
    timestamp: uint
  }
)

(define-map quality-metrics
  { company: principal, period: (string-ascii 20) }
  {
    incidents-count: uint,
    claims-prevented: uint,
    training-completion: uint,
    improvements-implemented: uint
  }
)

(define-map authorized-consultants
  { consultant: principal }
  { authorized: bool, company-name: (string-ascii 100) }
)

;; Private Functions
(define-private (is-authorized (user principal))
  (or
    (is-eq user contract-owner)
    (default-to false (get authorized (map-get? authorized-consultants { consultant: user })))
  )
)

;; Public Functions
(define-public (authorize-consultant (consultant principal) (company-name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-consultants
      { consultant: consultant }
      { authorized: true, company-name: company-name }
    ))
  )
)

(define-public (create-training-program
  (program-name (string-ascii 100))
  (description (string-ascii 200))
  (participants uint)
)
  (let
    (
      (program-id (+ (var-get training-counter) u1))
    )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    
    (map-set training-programs
      { program-id: program-id }
      {
        program-name: program-name,
        description: description,
        participants: participants,
        completion-rate: u0,
        created-by: tx-sender,
        timestamp: stacks-block-height
      }
    )
    
    (var-set training-counter program-id)
    (ok program-id)
  )
)

(define-public (record-completion
  (program-id uint)
  (participant principal)
  (score uint)
)
  (begin
    (asserts! (is-authorized tx-sender) err-unauthorized)
    (asserts! (is-some (map-get? training-programs { program-id: program-id })) err-not-found)
    
    (ok (map-set participant-completions
      { participant: participant, program-id: program-id }
      {
        completed: true,
        completion-date: stacks-block-height,
        score: score
      }
    ))
  )
)

(define-public (submit-improvement
  (area (string-ascii 100))
  (description (string-ascii 200))
  (impact-score uint)
)
  (let
    (
      (improvement-id (+ (var-get improvement-counter) u1))
    )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    
    (map-set process-improvements
      { improvement-id: improvement-id }
      {
        area: area,
        description: description,
        status: "proposed",
        impact-score: impact-score,
        implemented-by: tx-sender,
        timestamp: stacks-block-height
      }
    )
    
    (var-set improvement-counter improvement-id)
    (ok improvement-id)
  )
)

(define-public (report-incident
  (incident-type (string-ascii 50))
  (severity uint)
  (description (string-ascii 200))
  (root-cause (string-ascii 200))
  (preventive-action (string-ascii 200))
)
  (let
    (
      (incident-id (+ (var-get incident-counter) u1))
    )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    (asserts! (and (>= severity severity-minor) (<= severity severity-critical)) err-invalid-status)
    
    (map-set incident-reports
      { incident-id: incident-id }
      {
        incident-type: incident-type,
        severity: severity,
        description: description,
        root-cause: root-cause,
        preventive-action: preventive-action,
        reported-by: tx-sender,
        timestamp: stacks-block-height
      }
    )
    
    (var-set incident-counter incident-id)
    (ok incident-id)
  )
)

(define-public (update-quality-metrics
  (period (string-ascii 20))
  (incidents-count uint)
  (claims-prevented uint)
  (training-completion uint)
  (improvements-implemented uint)
)
  (begin
    (asserts! (is-authorized tx-sender) err-unauthorized)
    
    (ok (map-set quality-metrics
      { company: tx-sender, period: period }
      {
        incidents-count: incidents-count,
        claims-prevented: claims-prevented,
        training-completion: training-completion,
        improvements-implemented: improvements-implemented
      }
    ))
  )
)

;; Read-only Functions
(define-read-only (get-training-program (program-id uint))
  (ok (map-get? training-programs { program-id: program-id }))
)

(define-read-only (get-participant-completion (participant principal) (program-id uint))
  (ok (map-get? participant-completions { participant: participant, program-id: program-id }))
)

(define-read-only (get-improvement (improvement-id uint))
  (ok (map-get? process-improvements { improvement-id: improvement-id }))
)

(define-read-only (get-incident (incident-id uint))
  (ok (map-get? incident-reports { incident-id: incident-id }))
)

(define-read-only (get-quality-metrics (company principal) (period (string-ascii 20)))
  (ok (map-get? quality-metrics { company: company, period: period }))
)

(define-read-only (get-training-count)
  (ok (var-get training-counter))
)

(define-read-only (get-incident-count)
  (ok (var-get incident-counter))
)


;; title: claims-prevention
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

