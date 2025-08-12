;; Accessibility Ramp Installation Contract
;; Manages installation and maintenance of ADA-compliant curb ramps

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-INVALID-LOCATION (err u501))
(define-constant ERR-INVALID-DIMENSIONS (err u502))
(define-constant ERR-RAMP-NOT-FOUND (err u503))
(define-constant ERR-INVALID-STATUS (err u504))
(define-constant ERR-CONTRACTOR-NOT-FOUND (err u505))
(define-constant ERR-INVALID-COMPLIANCE (err u506))

;; Data Variables
(define-data-var next-ramp-id uint u1)
(define-data-var next-inspection-id uint u1)
(define-data-var total-ramps uint u0)
(define-data-var compliant-ramps uint u0)
(define-data-var ramps-needing-repair uint u0)

;; Data Maps
(define-map accessibility-ramps
  uint
  {
    location: {x: uint, y: uint},
    intersection: (string-ascii 100),
    ramp-type: (string-ascii 50), ;; perpendicular, parallel, combination
    slope-ratio: uint, ;; 1:12 for ADA compliance (stored as 12)
    width: uint, ;; inches
    length: uint, ;; inches
    surface-material: (string-ascii 50),
    ada-compliant: bool,
    installation-date: uint,
    last-inspection: uint,
    next-inspection: uint,
    status: uint, ;; 1=compliant, 2=minor-issues, 3=major-issues, 4=non-compliant
    contractor: (optional principal),
    installation-cost: uint,
    tactile-warning: bool, ;; detectable warning surface
    drainage-adequate: bool
  }
)

(define-map ramp-inspections
  uint
  {
    ramp-id: uint,
    inspector: principal,
    inspection-date: uint,
    slope-measurement: uint,
    width-measurement: uint,
    surface-condition: uint, ;; 1-10 scale
    tactile-condition: uint, ;; 1-10 scale
    drainage-rating: uint, ;; 1-10 scale
    overall-compliance: bool,
    issues-found: (string-ascii 500),
    recommendations: (string-ascii 500),
    next-inspection-due: uint
  }
)

(define-map ramp-contractors
  principal
  {
    name: (string-ascii 50),
    active: bool,
    ada-certified: bool,
    installations-completed: uint,
    compliance-rate: uint, ;; percentage
    average-cost: uint,
    specializations: (string-ascii 100)
  }
)

(define-map intersection-ramps
  (string-ascii 100)
  (list 4 uint) ;; Up to 4 ramps per intersection
)

(define-map compliance-violations
  uint
  {
    ramp-id: uint,
    violation-type: (string-ascii 100),
    severity: uint, ;; 1=minor, 2=major, 3=critical
    reported-date: uint,
    resolution-deadline: uint,
    resolved: bool,
    resolution-date: (optional uint)
  }
)

;; Read-only functions
(define-read-only (get-ramp (ramp-id uint))
  (map-get? accessibility-ramps ramp-id)
)

(define-read-only (get-inspection (inspection-id uint))
  (map-get? ramp-inspections inspection-id)
)

(define-read-only (get-contractor (contractor principal))
  (map-get? ramp-contractors contractor)
)

(define-read-only (get-ramps-at-intersection (intersection (string-ascii 100)))
  (default-to (list) (map-get? intersection-ramps intersection))
)

(define-read-only (get-compliance-violation (violation-id uint))
  (map-get? compliance-violations violation-id)
)

(define-read-only (get-total-ramps)
  (var-get total-ramps)
)

(define-read-only (get-compliant-ramps)
  (var-get compliant-ramps)
)

(define-read-only (get-compliance-rate)
  (if (> (var-get total-ramps) u0)
    (/ (* (var-get compliant-ramps) u100) (var-get total-ramps))
    u0)
)

(define-read-only (is-ada-compliant-slope (slope-ratio uint))
  (>= slope-ratio u12) ;; 1:12 or gentler (higher number = gentler slope)
)

(define-read-only (is-ada-compliant-width (width uint))
  (>= width u36) ;; Minimum 36 inches wide
)

(define-read-only (calculate-ramp-length (height uint) (slope-ratio uint))
  (* height slope-ratio) ;; Length = height * slope ratio
)

;; Public functions
(define-public (register-contractor
  (name (string-ascii 50))
  (ada-certified bool)
  (specializations (string-ascii 100)))
  (begin
    (asserts! (> (len name) u0) ERR-INVALID-LOCATION)
    (asserts! (> (len specializations) u0) ERR-INVALID-LOCATION)

    (map-set ramp-contractors tx-sender {
      name: name,
      active: true,
      ada-certified: ada-certified,
      installations-completed: u0,
      compliance-rate: u100,
      average-cost: u0,
      specializations: specializations
    })
    (ok true)
  )
)

(define-public (request-installation
  (location {x: uint, y: uint})
  (intersection (string-ascii 100))
  (ramp-type (string-ascii 50))
  (required-height uint)
  (surface-material (string-ascii 50))
  (tactile-warning bool))
  (let
    (
      (ramp-id (var-get next-ramp-id))
      (current-ramps (get-ramps-at-intersection intersection))
      (calculated-length (calculate-ramp-length required-height u12))
    )
    (asserts! (> (len intersection) u0) ERR-INVALID-LOCATION)
    (asserts! (> (len ramp-type) u0) ERR-INVALID-LOCATION)
    (asserts! (and (> required-height u0) (<= required-height u12)) ERR-INVALID-DIMENSIONS) ;; Max 12 inch curb
    (asserts! (> (len surface-material) u0) ERR-INVALID-LOCATION)

    ;; Create ramp record
    (map-set accessibility-ramps ramp-id {
      location: location,
      intersection: intersection,
      ramp-type: ramp-type,
      slope-ratio: u12, ;; ADA compliant 1:12
      width: u48, ;; Standard 48 inches
      length: calculated-length,
      surface-material: surface-material,
      ada-compliant: true, ;; Designed to be compliant
      installation-date: u0, ;; Not yet installed
      last-inspection: u0,
      next-inspection: u0,
      status: u1, ;; Will be compliant when installed
      contractor: none,
      installation-cost: u0,
      tactile-warning: tactile-warning,
      drainage-adequate: true ;; Assumed adequate in design
    })

    ;; Update intersection mapping
    (map-set intersection-ramps intersection
      (unwrap-panic (as-max-len? (append current-ramps ramp-id) u4)))

    ;; Update counters
    (var-set next-ramp-id (+ ramp-id u1))
    (var-set total-ramps (+ (var-get total-ramps) u1))

    (ok ramp-id)
  )
)

(define-public (assign-installation (ramp-id uint) (contractor principal) (estimated-cost uint))
  (let
    (
      (ramp (unwrap! (get-ramp ramp-id) ERR-RAMP-NOT-FOUND))
      (contractor-info (unwrap! (get-contractor contractor) ERR-CONTRACTOR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (get active contractor-info) ERR-CONTRACTOR-NOT-FOUND)
    (asserts! (get ada-certified contractor-info) ERR-INVALID-COMPLIANCE)
    (asserts! (is-eq (get installation-date ramp) u0) ERR-INVALID-STATUS) ;; Not yet installed
    (asserts! (> estimated-cost u0) ERR-INVALID-DIMENSIONS)

    ;; Assign contractor
    (map-set accessibility-ramps ramp-id (merge ramp {
      contractor: (some contractor),
      installation-cost: estimated-cost
    }))

    (ok true)
  )
)

(define-public (complete-installation (ramp-id uint) (actual-slope uint) (actual-width uint))
  (let
    (
      (ramp (unwrap! (get-ramp ramp-id) ERR-RAMP-NOT-FOUND))
      (contractor-principal (unwrap! (get contractor ramp) ERR-CONTRACTOR-NOT-FOUND))
      (contractor-info (unwrap! (get-contractor contractor-principal) ERR-CONTRACTOR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender contractor-principal) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get installation-date ramp) u0) ERR-INVALID-STATUS) ;; Not yet installed
    (asserts! (> actual-slope u0) ERR-INVALID-DIMENSIONS)
    (asserts! (> actual-width u0) ERR-INVALID-DIMENSIONS)

    ;; Complete installation
    (let
      (
        (is-compliant (and
          (is-ada-compliant-slope actual-slope)
          (is-ada-compliant-width actual-width)
          (get tactile-warning ramp)))
      )
      (map-set accessibility-ramps ramp-id (merge ramp {
        slope-ratio: actual-slope,
        width: actual-width,
        installation-date: block-height,
        last-inspection: block-height,
        next-inspection: (+ block-height u2190), ;; 3 months
        ada-compliant: is-compliant,
        status: (if is-compliant u1 u4) ;; compliant or non-compliant
      }))

      ;; Update contractor stats
      (let
        (
          (completed-installations (+ (get installations-completed contractor-info) u1))
          (current-compliant (* (get compliance-rate contractor-info) (get installations-completed contractor-info)))
          (new-compliant (+ current-compliant (if is-compliant u100 u0)))
          (new-compliance-rate (/ new-compliant completed-installations))
        )
        (map-set ramp-contractors contractor-principal (merge contractor-info {
          installations-completed: completed-installations,
          compliance-rate: new-compliance-rate
        }))
      )

      ;; Update global compliance counter
      (if is-compliant
        (var-set compliant-ramps (+ (var-get compliant-ramps) u1))
        (var-set ramps-needing-repair (+ (var-get ramps-needing-repair) u1)))

      (ok is-compliant)
    )
  )
)

(define-public (conduct-inspection
  (ramp-id uint)
  (slope-measurement uint)
  (width-measurement uint)
  (surface-condition uint)
  (tactile-condition uint)
  (drainage-rating uint)
  (issues-found (string-ascii 500))
  (recommendations (string-ascii 500)))
  (let
    (
      (inspection-id (var-get next-inspection-id))
      (ramp (unwrap! (get-ramp ramp-id) ERR-RAMP-NOT-FOUND))
      (overall-compliance (and
        (is-ada-compliant-slope slope-measurement)
        (is-ada-compliant-width width-measurement)
        (>= surface-condition u7)
        (>= tactile-condition u7)
        (>= drainage-rating u7)))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (get installation-date ramp) u0) ERR-INVALID-STATUS) ;; Must be installed
    (asserts! (> slope-measurement u0) ERR-INVALID-DIMENSIONS)
    (asserts! (> width-measurement u0) ERR-INVALID-DIMENSIONS)
    (asserts! (and (>= surface-condition u1) (<= surface-condition u10)) ERR-INVALID-DIMENSIONS)
    (asserts! (and (>= tactile-condition u1) (<= tactile-condition u10)) ERR-INVALID-DIMENSIONS)
    (asserts! (and (>= drainage-rating u1) (<= drainage-rating u10)) ERR-INVALID-DIMENSIONS)

    ;; Create inspection record
    (map-set ramp-inspections inspection-id {
      ramp-id: ramp-id,
      inspector: tx-sender,
      inspection-date: block-height,
      slope-measurement: slope-measurement,
      width-measurement: width-measurement,
      surface-condition: surface-condition,
      tactile-condition: tactile-condition,
      drainage-rating: drainage-rating,
      overall-compliance: overall-compliance,
      issues-found: issues-found,
      recommendations: recommendations,
      next-inspection-due: (+ block-height u4380) ;; 6 months
    })

    ;; Update ramp status
    (let
      (
        (new-status (if overall-compliance u1
                    (if (and (>= surface-condition u5) (>= tactile-condition u5)) u2
                    (if (and (>= surface-condition u3) (>= tactile-condition u3)) u3 u4))))
        (was-compliant (get ada-compliant ramp))
      )
      (map-set accessibility-ramps ramp-id (merge ramp {
        last-inspection: block-height,
        next-inspection: (+ block-height u4380),
        ada-compliant: overall-compliance,
        status: new-status,
        drainage-adequate: (>= drainage-rating u7)
      }))

      ;; Update compliance counters
      (if (and was-compliant (not overall-compliance))
        (begin
          (var-set compliant-ramps (- (var-get compliant-ramps) u1))
          (var-set ramps-needing-repair (+ (var-get ramps-needing-repair) u1)))
        (if (and (not was-compliant) overall-compliance)
          (begin
            (var-set compliant-ramps (+ (var-get compliant-ramps) u1))
            (var-set ramps-needing-repair (- (var-get ramps-needing-repair) u1)))
          true))
    )

    ;; Update inspection ID counter
    (var-set next-inspection-id (+ inspection-id u1))

    (ok inspection-id)
  )
)

(define-public (report-violation
  (ramp-id uint)
  (violation-type (string-ascii 100))
  (severity uint)
  (resolution-days uint))
  (let
    (
      (violation-id block-height)
      (ramp (unwrap! (get-ramp ramp-id) ERR-RAMP-NOT-FOUND))
    )
    (asserts! (> (len violation-type) u0) ERR-INVALID-LOCATION)
    (asserts! (and (>= severity u1) (<= severity u3)) ERR-INVALID-DIMENSIONS)
    (asserts! (and (> resolution-days u0) (<= resolution-days u365)) ERR-INVALID-DIMENSIONS)

    ;; Create violation record
    (map-set compliance-violations violation-id {
      ramp-id: ramp-id,
      violation-type: violation-type,
      severity: severity,
      reported-date: block-height,
      resolution-deadline: (+ block-height resolution-days),
      resolved: false,
      resolution-date: none
    })

    ;; Update ramp status based on severity
    (map-set accessibility-ramps ramp-id (merge ramp {
      status: (if (is-eq severity u3) u4 ;; critical = non-compliant
               (if (is-eq severity u2) u3 ;; major = major issues
               u2)), ;; minor = minor issues
      ada-compliant: (if (is-eq severity u3) false (get ada-compliant ramp))
    }))

    (ok violation-id)
  )
)

(define-public (resolve-violation (violation-id uint))
  (let
    (
      (violation (unwrap! (get-compliance-violation violation-id) ERR-RAMP-NOT-FOUND))
      (ramp (unwrap! (get-ramp (get ramp-id violation)) ERR-RAMP-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (get resolved violation)) ERR-INVALID-STATUS)

    ;; Mark violation as resolved
    (map-set compliance-violations violation-id (merge violation {
      resolved: true,
      resolution-date: (some block-height)
    }))

    ;; Schedule re-inspection
    (map-set accessibility-ramps (get ramp-id violation) (merge ramp {
      next-inspection: (+ block-height u30) ;; Re-inspect in 30 days
    }))

    (ok true)
  )
)
