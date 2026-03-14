;; title: language_translation_service_registry
;; version: 1.0.0
;; summary: Smart contract for Language Translation Service Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-map services
  { service-id: uint }
  {
    provider: principal,
    name: (string-ascii 100),
    source-language: (string-ascii 50),
    target-language: (string-ascii 50),
    price-per-word: uint,
    active: bool,
    created-at: uint
  }
)

(define-map service-ratings
  { service-id: uint, reviewer: principal }
  { rating: uint, review: (string-ascii 200) }
)

(define-map provider-reputation
  { provider: principal }
  { total-ratings: uint, average-rating: uint, completed-jobs: uint }
)

(define-data-var next-service-id uint u1)
(define-data-var total-services uint u0)

(define-public (register-service
  (name (string-ascii 100))
  (source-lang (string-ascii 50))
  (target-lang (string-ascii 50))
  (price-per-word uint)
)
  (let ((service-id (var-get next-service-id)))
    (if (and (> (len name) u0) (> price-per-word u0))
      (begin
        (map-set services
          { service-id: service-id }
          {
            provider: tx-sender,
            name: name,
            source-language: source-lang,
            target-language: target-lang,
            price-per-word: price-per-word,
            active: true,
            created-at: burn-block-height
          }
        )
        (var-set next-service-id (+ service-id u1))
        (var-set total-services (+ (var-get total-services) u1))
        (ok service-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (update-service
  (service-id uint)
  (price-per-word uint)
  (active bool)
)
  (match (map-get? services { service-id: service-id })
    service (if (is-eq (get provider service) tx-sender)
      (begin
        (map-set services
          { service-id: service-id }
          (merge service { price-per-word: price-per-word, active: active })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (rate-service
  (service-id uint)
  (rating uint)
  (review (string-ascii 200))
)
  (if (and (> rating u0) (<= rating u5))
    (match (map-get? services { service-id: service-id })
      service (begin
        (map-set service-ratings
          { service-id: service-id, reviewer: tx-sender }
          { rating: rating, review: review }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
    (err ERR-INVALID-INPUT)
  )
)

(define-read-only (get-service (service-id uint))
  (map-get? services { service-id: service-id })
)

(define-read-only (get-service-rating
  (service-id uint)
  (reviewer principal)
)
  (map-get? service-ratings { service-id: service-id, reviewer: reviewer })
)

(define-read-only (get-total-services)
  (ok (var-get total-services))
)
