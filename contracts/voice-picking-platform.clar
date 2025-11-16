
(define-data-var system-id-counter uint u0)
(define-data-var session-id-counter uint u0)
(define-data-var total-picks uint u0)
(define-data-var total-accuracy-count uint u0)

(define-map voice-systems
  { system-id: uint }
  { warehouse-name: (string-ascii 100), implementation-date: uint, status: (string-ascii 20) }
)

(define-map vocabulary-modules
  { vocab-id: uint }
  { system-id: uint, language: (string-ascii 30), vocabulary-set: (string-ascii 100), completion-status: bool }
)

(define-map picking-sessions
  { session-id: uint }
  { operator-id: principal, system-id: uint, picks-count: uint, accuracy-rating: uint }
)

(define-map accuracy-records
  { accuracy-id: uint }
  { session-id: uint, operator-id: principal, correct-picks: uint, error-picks: uint }
)

(define-map productivity-metrics
  { metric-id: uint }
  { session-id: uint, picks-per-hour: uint, efficiency-score: uint, timestamp: uint }
)

(define-public (deploy-voice-system (warehouse-name (string-ascii 100)) (implementation-date uint))
  (let ((system-id (var-get system-id-counter)))
    (map-set voice-systems { system-id: system-id }
      { warehouse-name: warehouse-name, implementation-date: implementation-date, status: "active" }
    )
    (var-set system-id-counter (+ system-id u1))
    (ok system-id)
  )
)

(define-public (create-vocabulary-module (system-id uint) (language (string-ascii 30)) (vocabulary-set (string-ascii 100)))
  (let ((vocab-id (var-get system-id-counter)))
    (map-set vocabulary-modules { vocab-id: vocab-id }
      { system-id: system-id, language: language, vocabulary-set: vocabulary-set, completion-status: false }
    )
    (var-set system-id-counter (+ vocab-id u1))
    (ok vocab-id)
  )
)

(define-public (complete-vocabulary-training (vocab-id uint))
  (match (map-get? vocabulary-modules { vocab-id: vocab-id })
    module
      (begin
        (map-set vocabulary-modules { vocab-id: vocab-id }
          (merge module { completion-status: true })
        )
        (ok true)
      )
    (err u1)
  )
)

(define-public (start-picking-session (operator-id principal) (system-id uint))
  (let ((session-id (var-get session-id-counter)))
    (map-set picking-sessions { session-id: session-id }
      { operator-id: operator-id, system-id: system-id, picks-count: u0, accuracy-rating: u0 }
    )
    (var-set session-id-counter (+ session-id u1))
    (ok session-id)
  )
)

(define-public (record-accuracy (session-id uint) (operator-id principal) (correct-picks uint) (error-picks uint))
  (let ((accuracy-id (var-get system-id-counter)))
    (let ((total-picks-in-session (+ correct-picks error-picks)))
      (map-set accuracy-records { accuracy-id: accuracy-id }
        { session-id: session-id, operator-id: operator-id, correct-picks: correct-picks, error-picks: error-picks }
      )
      (if (> total-picks-in-session u0)
        (let ((accuracy-percentage (/ (* correct-picks u100) total-picks-in-session)))
          (match (map-get? picking-sessions { session-id: session-id })
            session
              (begin
                (map-set picking-sessions { session-id: session-id }
                  (merge session { picks-count: total-picks-in-session, accuracy-rating: accuracy-percentage })
                )
                (var-set total-picks (+ (var-get total-picks) total-picks-in-session))
                (var-set total-accuracy-count (+ (var-get total-accuracy-count) correct-picks))
              )
              true
          )
        )
        true
      )
      (var-set system-id-counter (+ accuracy-id u1))
      (ok accuracy-id)
    )
  )
)

(define-public (log-productivity (session-id uint) (picks-per-hour uint) (efficiency-score uint))
  (if (<= efficiency-score u100)
    (let ((metric-id (var-get system-id-counter)))
      (map-set productivity-metrics { metric-id: metric-id }
        { session-id: session-id, picks-per-hour: picks-per-hour, efficiency-score: efficiency-score, timestamp: u0 }
      )
      (var-set system-id-counter (+ metric-id u1))
      (ok metric-id)
    )
    (err u2)
  )
)

(define-read-only (get-voice-system (system-id uint))
  (map-get? voice-systems { system-id: system-id })
)

(define-read-only (get-vocabulary-module (vocab-id uint))
  (map-get? vocabulary-modules { vocab-id: vocab-id })
)

(define-read-only (get-picking-session (session-id uint))
  (map-get? picking-sessions { session-id: session-id })
)

(define-read-only (get-accuracy-record (accuracy-id uint))
  (map-get? accuracy-records { accuracy-id: accuracy-id })
)

(define-read-only (get-productivity-metric (metric-id uint))
  (map-get? productivity-metrics { metric-id: metric-id })
)

(define-read-only (warehouse-total-picks)
  (var-get total-picks)
)

(define-read-only (warehouse-total-accuracy-count)
  (var-get total-accuracy-count)
)

