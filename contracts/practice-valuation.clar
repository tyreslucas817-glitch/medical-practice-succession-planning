
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-OWNER (err u100))
(define-constant ERR-INVALID-PRACTICE (err u101))
(define-constant ERR-UNAUTHORIZED (err u102))
(define-constant ERR-PRACTICE-EXISTS (err u103))
(define-constant ERR-INVALID-VALUATION (err u104))
(define-constant ERR-NO-MATCH (err u105))

(define-data-var next-practice-id uint u1)
(define-data-var next-buyer-id uint u1)
(define-data-var next-transition-id uint u1)

(define-map practices
  { practice-id: uint }
  { owner: principal, practice-name: (string-ascii 128), valuation: uint, revenue: uint, status: (string-ascii 32), created-at: uint })

(define-map practice-buyers
  { buyer-id: uint }
  { buyer: principal, qualification-score: uint, interest-areas: (string-ascii 256), status: (string-ascii 32) })

(define-map transitions
  { transition-id: uint }
  { practice-id: uint, buyer-id: uint, start-date: uint, end-date: uint, integration-status: (string-ascii 32), progress: uint })

(define-map buyer-profiles
  { buyer: principal }
  { total-practices-matched: uint, successful-transitions: uint })

(define-public (register-practice (name (string-ascii 128)) (valuation uint) (revenue uint))
  (let ((practice-id (var-get next-practice-id)))
    (asserts! (> valuation u0) ERR-INVALID-VALUATION)
    (asserts! (> revenue u0) ERR-INVALID-VALUATION)
    (map-set practices
      { practice-id: practice-id }
      { owner: tx-sender, practice-name: name, valuation: valuation, revenue: revenue, status: "active", created-at: u0 })
    (var-set next-practice-id (+ practice-id u1))
    (ok practice-id)))

(define-public (register-buyer (qualification-score uint) (interests (string-ascii 256)))
  (let ((buyer-id (var-get next-buyer-id)))
    (asserts! (<= qualification-score u100) ERR-INVALID-VALUATION)
    (map-set practice-buyers
      { buyer-id: buyer-id }
      { buyer: tx-sender, qualification-score: qualification-score, interest-areas: interests, status: "active" })
    (map-set buyer-profiles
      { buyer: tx-sender }
      { total-practices-matched: u0, successful-transitions: u0 })
    (var-set next-buyer-id (+ buyer-id u1))
    (ok buyer-id)))

(define-public (initiate-transition (practice-id uint) (buyer-id uint) (duration-blocks uint))
  (let ((transition-id (var-get next-transition-id))
        (practice (map-get? practices { practice-id: practice-id }))
        (buyer (map-get? practice-buyers { buyer-id: buyer-id })))
    (asserts! (is-some practice) ERR-INVALID-PRACTICE)
    (asserts! (is-some buyer) ERR-NO-MATCH)
    (map-set transitions
      { transition-id: transition-id }
      { practice-id: practice-id, buyer-id: buyer-id, start-date: u0, end-date: duration-blocks, integration-status: "pending", progress: u0 })
    (var-set next-transition-id (+ transition-id u1))
    (ok transition-id)))

(define-public (update-transition-progress (transition-id uint) (progress-percentage uint))
  (let ((transition (map-get? transitions { transition-id: transition-id })))
    (asserts! (is-some transition) ERR-INVALID-PRACTICE)
    (asserts! (<= progress-percentage u100) ERR-INVALID-VALUATION)
    (let ((current-transition (unwrap-panic transition)))
      (map-set transitions
        { transition-id: transition-id }
        (merge current-transition { progress: progress-percentage, integration-status: "in-progress" }))
      (ok progress-percentage))))

(define-public (complete-transition (transition-id uint))
  (let ((transition (map-get? transitions { transition-id: transition-id })))
    (asserts! (is-some transition) ERR-INVALID-PRACTICE)
    (let ((current-transition (unwrap-panic transition)))
      (map-set transitions
        { transition-id: transition-id }
        (merge current-transition { integration-status: "completed", progress: u100 }))
      (ok true))))

(define-read-only (get-practice (practice-id uint))
  (map-get? practices { practice-id: practice-id }))

(define-read-only (get-buyer (buyer-id uint))
  (map-get? practice-buyers { buyer-id: buyer-id }))

(define-read-only (get-transition (transition-id uint))
  (map-get? transitions { transition-id: transition-id }))

(define-read-only (get-buyer-profile (buyer principal))
  (map-get? buyer-profiles { buyer: buyer }))

