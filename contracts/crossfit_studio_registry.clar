;; title: crossfit_studio_registry
;; version: 1.0.0
;; summary: Smart contract for Crossfit Studio Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var studio-counter uint u0)

(define-map studios
  { studio-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    location: (string-ascii 150),
    capacity: uint,
    created-at: uint,
    active: bool
  }
)

(define-map memberships
  { studio-id: uint, member: principal }
  {
    joined-at: uint,
    status: (string-ascii 20),
    tier: (string-ascii 20)
  }
)

(define-map studio-classes
  { studio-id: uint, class-id: uint }
  {
    name: (string-ascii 50),
    instructor: principal,
    capacity: uint,
    scheduled-at: uint
  }
)

(define-read-only (get-studio (studio-id uint))
  (map-get? studios { studio-id: studio-id })
)

(define-read-only (get-membership (studio-id uint) (member principal))
  (map-get? memberships { studio-id: studio-id, member: member })
)

(define-read-only (get-total-studios)
  (ok (var-get studio-counter))
)

(define-public (register-studio (name (string-ascii 100)) (location (string-ascii 150)) (capacity uint))
  (let
    (
      (new-id (+ (var-get studio-counter) u1))
    )
    (if (> capacity u0)
      (begin
        (map-set studios
          { studio-id: new-id }
          {
            name: name,
            owner: tx-sender,
            location: location,
            capacity: capacity,
            created-at: burn-block-height,
            active: true
          }
        )
        (var-set studio-counter new-id)
        (ok new-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (add-member (studio-id uint) (member principal) (tier (string-ascii 20)))
  (let
    (
      (studio (map-get? studios { studio-id: studio-id }))
    )
    (if (is-some studio)
      (begin
        (map-set memberships
          { studio-id: studio-id, member: member }
          {
            joined-at: burn-block-height,
            status: "active",
            tier: tier
          }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (deactivate-studio (studio-id uint))
  (let
    (
      (studio (map-get? studios { studio-id: studio-id }))
    )
    (if (is-some studio)
      (if (is-eq (get owner (unwrap-panic studio)) tx-sender)
        (begin
          (map-set studios
            { studio-id: studio-id }
            (merge (unwrap-panic studio) { active: false })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (schedule-class (studio-id uint) (class-id uint) (class-name (string-ascii 50)) (instructor principal) (capacity uint))
  (let
    (
      (studio (map-get? studios { studio-id: studio-id }))
    )
    (if (is-some studio)
      (begin
        (map-set studio-classes
          { studio-id: studio-id, class-id: class-id }
          {
            name: class-name,
            instructor: instructor,
            capacity: capacity,
            scheduled-at: burn-block-height
          }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (remove-member (studio-id uint) (member principal))
  (let
    (
      (membership (map-get? memberships { studio-id: studio-id, member: member }))
    )
    (if (is-some membership)
      (begin
        (map-delete memberships { studio-id: studio-id, member: member })
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)
