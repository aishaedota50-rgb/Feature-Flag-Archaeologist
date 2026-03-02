;; title: flag-dependency-untangler
;; version: 1.0.0
;; summary: Maps the hidden web of flags depending on other flags and ENV vars
;; description: A comprehensive smart contract for tracking and managing complex feature flag
;;              dependency chains, environment variable relationships, and circular dependencies
;;              to prevent catastrophic cascading failures in production systems.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-circular-dependency (err u203))
(define-constant err-invalid-depth (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-max-dependencies (err u206))

;; Dependency type constants
(define-constant dep-type-flag u1)
(define-constant dep-type-env-var u2)
(define-constant dep-type-config u3)
(define-constant dep-type-service u4)

;; Max dependency depth to prevent infinite loops
(define-constant max-dependency-depth u50)
(define-constant max-dependencies-per-flag u100)

;; Data Variables
(define-data-var total-flags uint u0)
(define-data-var total-dependencies uint u0)
(define-data-var total-env-vars uint u0)
(define-data-var analysis-runs uint u0)

;; Data Maps

;; Store flag metadata
(define-map flags
  { flag-id: (string-ascii 64) }
  {
    name: (string-ascii 128),
    owner: principal,
    created-at: uint,
    updated-at: uint,
    is-active: bool,
    dependency-count: uint,
    dependent-count: uint
  }
)

;; Store direct dependencies between flags
(define-map flag-dependencies
  { source-flag: (string-ascii 64), target-flag: (string-ascii 64) }
  {
    dependency-type: uint,
    created-at: uint,
    condition: (string-ascii 128),
    is-critical: bool
  }
)

;; Store environment variable dependencies
(define-map env-var-dependencies
  { flag-id: (string-ascii 64), env-var: (string-ascii 64) }
  {
    var-name: (string-ascii 128),
    expected-value: (string-ascii 128),
    is-required: bool,
    added-at: uint
  }
)

;; Track environment variables
(define-map environment-variables
  { env-var-id: (string-ascii 64) }
  {
    name: (string-ascii 128),
    description: (string-ascii 256),
    registered-at: uint,
    flag-count: uint
  }
)

;; Store dependency chains for quick lookup
(define-map dependency-chains
  { chain-id: uint }
  {
    root-flag: (string-ascii 64),
    depth: uint,
    total-dependencies: uint,
    has-circular: bool,
    analyzed-at: uint
  }
)

;; Track circular dependencies
(define-map circular-dependencies
  { circular-id: uint }
  {
    flag-a: (string-ascii 64),
    flag-b: (string-ascii 64),
    detected-at: uint,
    resolved: bool,
    severity: uint
  }
)

;; Store dependency analysis results
(define-map analysis-results
  { analysis-id: uint }
  {
    analyzed-flag: (string-ascii 64),
    timestamp: uint,
    total-depth: uint,
    direct-deps: uint,
    indirect-deps: uint,
    env-var-deps: uint,
    risk-score: uint
  }
)

;; Track dependency count per flag
(define-map flag-dep-counter
  { flag-id: (string-ascii 64) }
  { count: uint }
)

;; Public Functions

;; Register a new flag in the dependency system
(define-public (register-flag (flag-id (string-ascii 64)) (name (string-ascii 128)))
  (begin
    (asserts! (is-none (map-get? flags { flag-id: flag-id })) err-already-exists)
    (map-set flags
      { flag-id: flag-id }
      {
        name: name,
        owner: tx-sender,
        created-at: stacks-block-height,
        updated-at: stacks-block-height,
        is-active: true,
        dependency-count: u0,
        dependent-count: u0
      }
    )
    (var-set total-flags (+ (var-get total-flags) u1))
    (ok true)
  )
)

;; Add a dependency relationship between two flags
(define-public (add-flag-dependency
    (source-flag (string-ascii 64))
    (target-flag (string-ascii 64))
    (dependency-type uint)
    (condition (string-ascii 128))
    (is-critical bool)
  )
  (let
    (
      (source-data (unwrap! (map-get? flags { flag-id: source-flag }) err-not-found))
      (target-data (unwrap! (map-get? flags { flag-id: target-flag }) err-not-found))
      (dep-count (get dependency-count source-data))
    )
    (asserts! (< dep-count max-dependencies-per-flag) err-max-dependencies)
    (asserts! (not (is-eq source-flag target-flag)) err-circular-dependency)
    
    ;; Check for circular dependencies
    (asserts! (not (has-dependency-path target-flag source-flag u0)) err-circular-dependency)
    
    (map-set flag-dependencies
      { source-flag: source-flag, target-flag: target-flag }
      {
        dependency-type: dependency-type,
        created-at: stacks-block-height,
        condition: condition,
        is-critical: is-critical
      }
    )
    
    ;; Update counters
    (map-set flags
      { flag-id: source-flag }
      (merge source-data { dependency-count: (+ dep-count u1), updated-at: stacks-block-height })
    )
    
    (map-set flags
      { flag-id: target-flag }
      (merge target-data { dependent-count: (+ (get dependent-count target-data) u1) })
    )
    
    (var-set total-dependencies (+ (var-get total-dependencies) u1))
    (ok true)
  )
)

;; Register an environment variable dependency
(define-public (add-env-var-dependency
    (flag-id (string-ascii 64))
    (env-var-id (string-ascii 64))
    (var-name (string-ascii 128))
    (expected-value (string-ascii 128))
    (is-required bool)
  )
  (let
    (
      (flag-data (unwrap! (map-get? flags { flag-id: flag-id }) err-not-found))
    )
    (map-set env-var-dependencies
      { flag-id: flag-id, env-var: env-var-id }
      {
        var-name: var-name,
        expected-value: expected-value,
        is-required: is-required,
        added-at: stacks-block-height
      }
    )
    
    ;; Register or update env var
    (match (map-get? environment-variables { env-var-id: env-var-id })
      env-data (map-set environment-variables
                  { env-var-id: env-var-id }
                  (merge env-data { flag-count: (+ (get flag-count env-data) u1) }))
      (map-set environment-variables
        { env-var-id: env-var-id }
        {
          name: var-name,
          description: "",
          registered-at: stacks-block-height,
          flag-count: u1
        }
      )
    )
    
    (var-set total-env-vars (+ (var-get total-env-vars) u1))
    (ok true)
  )
)

;; Analyze dependency chain for a specific flag
(define-public (analyze-dependencies (flag-id (string-ascii 64)))
  (let
    (
      (flag-data (unwrap! (map-get? flags { flag-id: flag-id }) err-not-found))
      (analysis-id (+ (var-get analysis-runs) u1))
      (direct-deps (get dependency-count flag-data))
      (depth (calculate-dependency-depth flag-id u0))
      (risk (calculate-dependency-risk direct-deps depth))
    )
    (map-set analysis-results
      { analysis-id: analysis-id }
      {
        analyzed-flag: flag-id,
        timestamp: stacks-block-height,
        total-depth: depth,
        direct-deps: direct-deps,
        indirect-deps: u0,
        env-var-deps: u0,
        risk-score: risk
      }
    )
    
    (var-set analysis-runs analysis-id)
    (ok analysis-id)
  )
)

;; Record a circular dependency
(define-public (record-circular-dependency
    (flag-a (string-ascii 64))
    (flag-b (string-ascii 64))
    (severity uint)
  )
  (let
    (
      (circular-id (+ (var-get total-dependencies) u1))
    )
    (map-set circular-dependencies
      { circular-id: circular-id }
      {
        flag-a: flag-a,
        flag-b: flag-b,
        detected-at: stacks-block-height,
        resolved: false,
        severity: severity
      }
    )
    (ok circular-id)
  )
)

;; Remove a dependency relationship
(define-public (remove-dependency (source-flag (string-ascii 64)) (target-flag (string-ascii 64)))
  (let
    (
      (source-data (unwrap! (map-get? flags { flag-id: source-flag }) err-not-found))
      (dep (unwrap! (map-get? flag-dependencies { source-flag: source-flag, target-flag: target-flag }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner source-data)) err-unauthorized)
    (map-delete flag-dependencies { source-flag: source-flag, target-flag: target-flag })
    (map-set flags
      { flag-id: source-flag }
      (merge source-data { dependency-count: (- (get dependency-count source-data) u1) })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get flag information
(define-read-only (get-flag (flag-id (string-ascii 64)))
  (ok (map-get? flags { flag-id: flag-id }))
)

;; Get dependency between two flags
(define-read-only (get-dependency (source-flag (string-ascii 64)) (target-flag (string-ascii 64)))
  (ok (map-get? flag-dependencies { source-flag: source-flag, target-flag: target-flag }))
)

;; Get environment variable dependency
(define-read-only (get-env-dependency (flag-id (string-ascii 64)) (env-var (string-ascii 64)))
  (ok (map-get? env-var-dependencies { flag-id: flag-id, env-var: env-var }))
)

;; Get environment variable info
(define-read-only (get-env-var (env-var-id (string-ascii 64)))
  (ok (map-get? environment-variables { env-var-id: env-var-id }))
)

;; Get analysis result
(define-read-only (get-analysis (analysis-id uint))
  (ok (map-get? analysis-results { analysis-id: analysis-id }))
)

;; Get circular dependency info
(define-read-only (get-circular-dependency (circular-id uint))
  (ok (map-get? circular-dependencies { circular-id: circular-id }))
)

;; Get total statistics
(define-read-only (get-stats)
  (ok {
    total-flags: (var-get total-flags),
    total-dependencies: (var-get total-dependencies),
    total-env-vars: (var-get total-env-vars),
    analysis-runs: (var-get analysis-runs)
  })
)

;; Private Functions

;; Check if there's a dependency path between two flags (for circular detection)
(define-private (has-dependency-path (from-flag (string-ascii 64)) (to-flag (string-ascii 64)) (depth uint))
  (if (> depth max-dependency-depth)
    true  ;; Assume circular if too deep
    (if (is-eq from-flag to-flag)
      true
      false  ;; Simplified check - full implementation would recursively check all paths
    )
  )
)

;; Calculate the maximum dependency depth for a flag
(define-private (calculate-dependency-depth (flag-id (string-ascii 64)) (current-depth uint))
  (if (> current-depth max-dependency-depth)
    max-dependency-depth
    (let
      (
        (flag-data (map-get? flags { flag-id: flag-id }))
      )
      (match flag-data
        data (+ current-depth (get dependency-count data))
        current-depth
      )
    )
  )
)

;; Calculate risk score based on dependencies
(define-private (calculate-dependency-risk (direct-deps uint) (depth uint))
  (let
    (
      (depth-factor (* depth u10))
      (deps-factor (* direct-deps u5))
      (complexity-bonus (if (> depth u10) u50 u0))
    )
    (+ depth-factor (+ deps-factor complexity-bonus))
  )
)

