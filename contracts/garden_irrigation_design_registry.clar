;; title: garden_irrigation_design_registry
;; version: 1.0.0
;; summary: Smart contract for Garden Irrigation Design Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var design-counter uint u0)
(define-data-var total-irrigated-area uint u0)

(define-map designs
  { design-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    location: (string-ascii 100),
    area-sqft: uint,
    water-requirement-gpm: uint,
    irrigation-type: (string-ascii 30),
    sprinkler-count: uint,
    created-at: uint,
    last-updated: uint
  }
)

(define-map designer-profiles
  { designer: principal }
  {
    company-name: (string-ascii 50),
    certification-level: (string-ascii 20),
    designs-created: uint,
    total-area-designed: uint
  }
)

(define-map design-reviews
  { design-id: uint }
  {
    reviewer: principal,
    approval-status: (string-ascii 15),
    review-notes: (string-ascii 200),
    review-timestamp: uint
  }
)

(define-public (register-designer (company-name (string-ascii 50)) (certification-level (string-ascii 20)))
  (let ((designer tx-sender))
    (match (map-get? designer-profiles { designer: designer })
      existing-profile (err ERR-ALREADY-EXISTS)
      (ok (map-set designer-profiles
        { designer: designer }
        {
          company-name: company-name,
          certification-level: certification-level,
          designs-created: u0,
          total-area-designed: u0
        }
      ))
    )
  )
)

(define-public (create-design (name (string-ascii 50)) (location (string-ascii 100)) (area-sqft uint) (water-requirement-gpm uint) (irrigation-type (string-ascii 30)) (sprinkler-count uint))
  (let (
    (design-id (+ (var-get design-counter) u1))
    (designer tx-sender)
  )
    (if (is-eq (len name) u0)
      (err ERR-INVALID-INPUT)
      (begin
        (map-set designs
          { design-id: design-id }
          {
            owner: designer,
            name: name,
            location: location,
            area-sqft: area-sqft,
            water-requirement-gpm: water-requirement-gpm,
            irrigation-type: irrigation-type,
            sprinkler-count: sprinkler-count,
            created-at: burn-block-height,
            last-updated: burn-block-height
          }
        )
        (var-set design-counter design-id)
        (var-set total-irrigated-area (+ (var-get total-irrigated-area) area-sqft))
        (ok design-id)
      )
    )
  )
)

(define-public (update-design (design-id uint) (new-water-requirement-gpm uint) (new-sprinkler-count uint))
  (let ((design (map-get? designs { design-id: design-id })))
    (match design
      existing-design
        (if (is-eq (get owner existing-design) tx-sender)
          (ok (map-set designs
            { design-id: design-id }
            (merge existing-design {
              water-requirement-gpm: new-water-requirement-gpm,
              sprinkler-count: new-sprinkler-count,
              last-updated: burn-block-height
            })
          ))
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (submit-design-review (design-id uint) (approval-status (string-ascii 15)) (review-notes (string-ascii 200)))
  (let ((design (map-get? designs { design-id: design-id })))
    (match design
      existing-design
        (ok (map-set design-reviews
          { design-id: design-id }
          {
            reviewer: tx-sender,
            approval-status: approval-status,
            review-notes: review-notes,
            review-timestamp: burn-block-height
          }
        ))
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-design (design-id uint))
  (map-get? designs { design-id: design-id })
)

(define-read-only (get-designer-profile (designer principal))
  (map-get? designer-profiles { designer: designer })
)

(define-read-only (get-design-review (design-id uint))
  (map-get? design-reviews { design-id: design-id })
)

(define-read-only (get-total-irrigated-area)
  (var-get total-irrigated-area)
)

(define-read-only (get-design-count)
  (var-get design-counter)
)
