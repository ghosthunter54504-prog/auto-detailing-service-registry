;; title: auto_detailing_service_registry
;; version: 1.0.0
;; summary: Smart contract for Auto Detailing Service Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-map services
  { service-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    price-usd: uint,
    rating: uint,
    total-reviews: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map service-providers
  { provider: principal }
  {
    business-name: (string-ascii 100),
    location: (string-ascii 100),
    phone: (string-ascii 20),
    service-count: uint,
    joined-at: uint
  }
)

(define-map reviews
  { review-id: uint }
  {
    service-id: uint,
    reviewer: principal,
    rating: uint,
    comment: (string-ascii 300),
    created-at: uint
  }
)

(define-data-var next-service-id uint u1)
(define-data-var next-review-id uint u1)

(define-public (register-provider (business-name (string-ascii 100)) (location (string-ascii 100)) (phone (string-ascii 20)))
  (let ((existing (map-get? service-providers { provider: tx-sender })))
    (if (is-some existing)
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set service-providers
          { provider: tx-sender }
          {
            business-name: business-name,
            location: location,
            phone: phone,
            service-count: u0,
            joined-at: burn-block-height
          }
        )
        (ok tx-sender)
      )
    )
  )
)

(define-public (create-service (name (string-ascii 100)) (description (string-ascii 500)) (price-usd uint))
  (let ((service-id (var-get next-service-id)))
    (match (map-get? service-providers { provider: tx-sender })
      provider-data
      (begin
        (map-set services
          { service-id: service-id }
          {
            owner: tx-sender,
            name: name,
            description: description,
            price-usd: price-usd,
            rating: u0,
            total-reviews: u0,
            created-at: burn-block-height,
            is-active: true
          }
        )
        (var-set next-service-id (+ service-id u1))
        (ok service-id)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)

(define-public (add-review (service-id uint) (rating uint) (comment (string-ascii 300)))
  (if (or (< rating u1) (> rating u5))
    (err ERR-INVALID-INPUT)
    (match (map-get? services { service-id: service-id })
      service-data
      (let ((review-id (var-get next-review-id)))
        (map-set reviews
          { review-id: review-id }
          {
            service-id: service-id,
            reviewer: tx-sender,
            rating: rating,
            comment: comment,
            created-at: burn-block-height
          }
        )
        (var-set next-review-id (+ review-id u1))
        (ok review-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (deactivate-service (service-id uint))
  (match (map-get? services { service-id: service-id })
    service-data
    (if (is-eq (get owner service-data) tx-sender)
      (begin
        (map-set services
          { service-id: service-id }
          (merge service-data { is-active: false })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-service (service-id uint))
  (map-get? services { service-id: service-id })
)

(define-read-only (get-provider-info (provider principal))
  (map-get? service-providers { provider: provider })
)

(define-read-only (get-review (review-id uint))
  (map-get? reviews { review-id: review-id })
)
