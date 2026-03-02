;; title: toggle-removal-risk-assessor
;; version: 1.0.0
;; summary: Predicts which deleted feature flags will cause mysterious production outages
;; description: A smart contract system for assessing the risk of removing ancient feature flags
;;              that have been toggled for years, tracking dependencies, usage patterns,
;;              and historical incidents to predict potential production issues.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-flag-not-found (err u101))
(define-constant err-invalid-risk-score (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-unauthorized (err u105))

;; Risk level constants
(define-constant risk-critical u5)
(define-constant risk-high u4)
(define-constant risk-medium u3)
(define-constant risk-low u2)
(define-constant risk-minimal u1)

;; Data Variables
(define-data-var total-flags-assessed uint u0)
(define-data-var total-incidents-recorded uint u0)
(define-data-var assessment-fee uint u1000000)

;; Data Maps
;; Store feature flag information
(define-map feature-flags
  { flag-id: (string-ascii 64) }
  {
    flag-name: (string-ascii 128),
    created-at: uint,
    last-accessed: uint,
    access-count: uint,
    owner: principal,
    status: (string-ascii 20),
    risk-score: uint,
    removal-attempts: uint
  }
)

;; Store risk assessment details
(define-map risk-assessments
  { flag-id: (string-ascii 64), assessment-id: uint }
  {
    assessor: principal,
    timestamp: uint,
    risk-level: uint,
    incident-probability: uint,
    impact-score: uint,
    dependency-count: uint,
    notes: (string-ascii 256)
  }
)

;; Store historical incidents related to flag removal
(define-map flag-incidents
  { incident-id: uint }
  {
    flag-id: (string-ascii 64),
    timestamp: uint,
    severity: uint,
    description: (string-ascii 256),
    resolved: bool,
    resolution-time: uint
  }
)

;; Track assessment count per flag
(define-map flag-assessment-count
  { flag-id: (string-ascii 64) }
  { count: uint }
)

;; Store assessor credentials
(define-map authorized-assessors
  { assessor: principal }
  { authorized: bool, assessment-count: uint }
)

;; Public Functions

;; Register a new feature flag for risk assessment
(define-public (register-flag (flag-id (string-ascii 64)) (flag-name (string-ascii 128)))
  (let
    (
      (current-block stacks-block-height)
    )
    (asserts! (is-none (map-get? feature-flags { flag-id: flag-id })) err-already-exists)
    (map-set feature-flags
      { flag-id: flag-id }
      {
        flag-name: flag-name,
        created-at: current-block,
        last-accessed: current-block,
        access-count: u0,
        owner: tx-sender,
        status: "active",
        risk-score: u0,
        removal-attempts: u0
      }
    )
    (var-set total-flags-assessed (+ (var-get total-flags-assessed) u1))
    (ok true)
  )
)

;; Submit a risk assessment for a feature flag
(define-public (submit-assessment 
    (flag-id (string-ascii 64))
    (risk-level uint)
    (incident-probability uint)
    (impact-score uint)
    (dependency-count uint)
    (notes (string-ascii 256))
  )
  (let
    (
      (flag-data (unwrap! (map-get? feature-flags { flag-id: flag-id }) err-flag-not-found))
      (assessment-count (default-to { count: u0 } (map-get? flag-assessment-count { flag-id: flag-id })))
      (new-count (+ (get count assessment-count) u1))
      (calculated-risk (calculate-risk-score risk-level incident-probability impact-score dependency-count))
    )
    (asserts! (<= risk-level risk-critical) err-invalid-risk-score)
    (asserts! (<= incident-probability u100) err-invalid-risk-score)
    (asserts! (<= impact-score u100) err-invalid-risk-score)
    
    ;; Store the assessment
    (map-set risk-assessments
      { flag-id: flag-id, assessment-id: new-count }
      {
        assessor: tx-sender,
        timestamp: stacks-block-height,
        risk-level: risk-level,
        incident-probability: incident-probability,
        impact-score: impact-score,
        dependency-count: dependency-count,
        notes: notes
      }
    )
    
    ;; Update flag risk score
    (map-set feature-flags
      { flag-id: flag-id }
      (merge flag-data { risk-score: calculated-risk, last-accessed: stacks-block-height })
    )
    
    ;; Update assessment count
    (map-set flag-assessment-count
      { flag-id: flag-id }
      { count: new-count }
    )
    
    (ok calculated-risk)
  )
)

;; Record an incident related to flag removal
(define-public (record-incident
    (flag-id (string-ascii 64))
    (severity uint)
    (description (string-ascii 256))
  )
  (let
    (
      (incident-id (+ (var-get total-incidents-recorded) u1))
      (flag-data (unwrap! (map-get? feature-flags { flag-id: flag-id }) err-flag-not-found))
    )
    (asserts! (<= severity u10) err-invalid-risk-score)
    
    (map-set flag-incidents
      { incident-id: incident-id }
      {
        flag-id: flag-id,
        timestamp: stacks-block-height,
        severity: severity,
        description: description,
        resolved: false,
        resolution-time: u0
      }
    )
    
    (var-set total-incidents-recorded incident-id)
    (ok incident-id)
  )
)

;; Mark an incident as resolved
(define-public (resolve-incident (incident-id uint))
  (let
    (
      (incident (unwrap! (map-get? flag-incidents { incident-id: incident-id }) err-flag-not-found))
    )
    (map-set flag-incidents
      { incident-id: incident-id }
      (merge incident { resolved: true, resolution-time: stacks-block-height })
    )
    (ok true)
  )
)

;; Update flag status (active, deprecated, removed)
(define-public (update-flag-status (flag-id (string-ascii 64)) (new-status (string-ascii 20)))
  (let
    (
      (flag-data (unwrap! (map-get? feature-flags { flag-id: flag-id }) err-flag-not-found))
    )
    (asserts! (is-eq tx-sender (get owner flag-data)) err-unauthorized)
    (map-set feature-flags
      { flag-id: flag-id }
      (merge flag-data { status: new-status })
    )
    (ok true)
  )
)

;; Authorize an assessor
(define-public (authorize-assessor (assessor principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-assessors
      { assessor: assessor }
      { authorized: true, assessment-count: u0 }
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get feature flag details
(define-read-only (get-flag-info (flag-id (string-ascii 64)))
  (ok (map-get? feature-flags { flag-id: flag-id }))
)

;; Get risk assessment details
(define-read-only (get-assessment (flag-id (string-ascii 64)) (assessment-id uint))
  (ok (map-get? risk-assessments { flag-id: flag-id, assessment-id: assessment-id }))
)

;; Get incident details
(define-read-only (get-incident (incident-id uint))
  (ok (map-get? flag-incidents { incident-id: incident-id }))
)

;; Get total flags assessed
(define-read-only (get-total-flags)
  (ok (var-get total-flags-assessed))
)

;; Get total incidents recorded
(define-read-only (get-total-incidents)
  (ok (var-get total-incidents-recorded))
)

;; Check if assessor is authorized
(define-read-only (is-authorized-assessor (assessor principal))
  (ok (default-to false (get authorized (map-get? authorized-assessors { assessor: assessor }))))
)

;; Get assessment count for a flag
(define-read-only (get-assessment-count (flag-id (string-ascii 64)))
  (ok (default-to u0 (get count (map-get? flag-assessment-count { flag-id: flag-id }))))
)

;; Private Functions

;; Calculate risk score based on multiple factors
(define-private (calculate-risk-score (risk-level uint) (probability uint) (impact uint) (dependencies uint))
  (let
    (
      (base-score (* risk-level u20))
      (prob-factor (/ (* probability u50) u100))
      (impact-factor (/ (* impact u30) u100))
      (dep-factor (if (> dependencies u10) u20 (* dependencies u2)))
    )
    (+ base-score (+ prob-factor (+ impact-factor dep-factor)))
  )
)

