;; GreenEnergy Smart Contract - Renewable Energy Project Funding

;; Define energy project status
(define-constant STAGE-PLANNING u1)
(define-constant STAGE-OPERATIONAL u2)
(define-constant STAGE-DISCONTINUED u3)
(define-constant STAGE-OVERDUE u4)

;; Error constants
(define-constant ERR_INSTALLATION_NOT_FOUND (err u400))
(define-constant ERR_CAPACITY_REACHED (err u401))
(define-constant ERR_INSTALLATION_FAILED (err u402))
(define-constant ERR_NOT_PROJECT_OWNER (err u403))
(define-constant ERR_STAGES_INCOMPLETE (err u404))
(define-constant ERR_INVALID_CAPACITY (err u405))
(define-constant ERR_INVALID_STAGES (err u406))
(define-constant ERR_INVALID_INVESTMENT (err u407))
(define-constant ERR_INVALID_INSTALLATION_ID (err u408))
(define-constant ERR_INVALID_STAGE (err u409))
(define-constant ERR_INSTALLATION_OVERDUE (err u410))
(define-constant ERR_INVALID_TIMEFRAME (err u411))

(define-map energy-installations 
    uint 
    {
        project-owner: principal, 
        capacity-target: uint, 
        investments-raised: uint, 
        build-stages: uint, 
        stages-completed: uint,
        stage: uint,
        discontinued: bool,
        completion-deadline: uint
    })

(define-map investor-stakes 
    {
        installation-id: uint, 
        investor: principal
    } 
    uint)

(define-data-var installation-counter uint u0)

;; Validation helper functions
(define-private (is-valid-capacity (capacity uint))
    (> capacity u0))

(define-private (is-valid-stages (stages uint))
    (and (> stages u0) (<= stages u10)))

(define-private (is-valid-timeframe (timeframe uint))
    (and 
        (> timeframe u0)
        (<= timeframe u52560)
    ))

(define-private (is-valid-installation-id (installation-id uint))
    (< installation-id (var-get installation-counter)))

(define-private (is-planning (installation uint))
    (let ((installation-data (unwrap! (map-get? energy-installations installation) false)))
        (is-eq (get stage installation-data) STAGE-PLANNING)))

(define-private (is-overdue (installation uint))
    (let ((installation-data (unwrap! (map-get? energy-installations installation) false)))
        (and (is-eq (get stage installation-data) STAGE-PLANNING)
             (>= block-height (get completion-deadline installation-data)))))

(define-public (register-installation (capacity-target uint) (build-stages uint) (timeframe uint))
    (begin
        (asserts! (is-valid-capacity capacity-target) ERR_INVALID_CAPACITY)
        (asserts! (is-valid-stages build-stages) ERR_INVALID_STAGES)
        (asserts! (is-valid-timeframe timeframe) ERR_INVALID_TIMEFRAME)
        (let ((id (var-get installation-counter)))
            (map-set energy-installations id {
                project-owner: tx-sender, 
                capacity-target: capacity-target, 
                investments-raised: u0, 
                build-stages: build-stages, 
                stages-completed: u0,
                stage: STAGE-PLANNING,
                discontinued: false,
                completion-deadline: (+ block-height timeframe)
            })
            (var-set installation-counter (+ id u1))
            (ok id)
        )
    )
)

(define-public (invest-in-installation (installation-id uint) (investment uint))
    (begin
        (asserts! (is-valid-installation-id installation-id) ERR_INVALID_INSTALLATION_ID)
        (asserts! (> investment u0) ERR_INVALID_INVESTMENT)
        (asserts! (is-planning installation-id) ERR_INVALID_STAGE)
        (asserts! (not (is-overdue installation-id)) ERR_INSTALLATION_OVERDUE)
        (let ((installation (unwrap! (map-get? energy-installations installation-id) ERR_INSTALLATION_NOT_FOUND)))
            (let ((investments-raised (get investments-raised installation)))
                (if (< investments-raised (get capacity-target installation))
                    (let ((new-investments (+ investments-raised investment)))
                        (begin
                            (try! (stx-transfer? investment tx-sender (get project-owner installation)))
                            (map-set energy-installations installation-id (merge installation {investments-raised: new-investments}))
                            (map-set investor-stakes {installation-id: installation-id, investor: tx-sender} investment)
                            (ok true)
                        ))
                    (ok false)
                )
            )
        )
    )
)

(define-public (complete-build-stage (installation-id uint))
    (begin
        (asserts! (is-valid-installation-id installation-id) ERR_INVALID_INSTALLATION_ID)
        (asserts! (is-planning installation-id) ERR_INVALID_STAGE)
        (asserts! (not (is-overdue installation-id)) ERR_INSTALLATION_OVERDUE)
        (let ((installation (unwrap! (map-get? energy-installations installation-id) ERR_INSTALLATION_NOT_FOUND)))
            (asserts! (is-eq tx-sender (get project-owner installation)) ERR_NOT_PROJECT_OWNER)
            (let ((stages-completed (get stages-completed installation))
                  (build-stages (get build-stages installation)))
                (if (< stages-completed build-stages)
                    (let ((new-stages-completed (+ stages-completed u1)))
                        (map-set energy-installations installation-id 
                            (merge installation {
                                stages-completed: new-stages-completed,
                                stage: (if (is-eq new-stages-completed build-stages) 
                                            STAGE-OPERATIONAL 
                                            STAGE-PLANNING)
                            }))
                        (ok true))
                    ERR_STAGES_INCOMPLETE
                )
            )
        )
    )
)

(define-public (withdraw-project-funds (installation-id uint))
    (begin
        (asserts! (is-valid-installation-id installation-id) ERR_INVALID_INSTALLATION_ID)
        (asserts! (not (is-overdue installation-id)) ERR_INSTALLATION_OVERDUE)
        (let ((installation (unwrap! (map-get? energy-installations installation-id) ERR_INSTALLATION_NOT_FOUND)))
            (asserts! (is-eq tx-sender (get project-owner installation)) ERR_NOT_PROJECT_OWNER)
            (asserts! (is-eq (get stage installation) STAGE-OPERATIONAL) ERR_STAGES_INCOMPLETE)
            (let ((stages-completed (get stages-completed installation))
                  (capacity-target (get capacity-target installation))
                  (investments-raised (get investments-raised installation)))
                (if (>= investments-raised capacity-target)
                    (begin
                        (try! (stx-transfer? 
                            (* (/ stages-completed (get build-stages installation)) investments-raised) 
                            (get project-owner installation) 
                            tx-sender))
                        (ok true))
                    (ok false)
                )
            )
        )
    )
)

(define-private (handle-investor-refund (installation-id uint))
    (let ((installation (unwrap! (map-get? energy-installations installation-id) ERR_INSTALLATION_NOT_FOUND)))
        (if (or (< (get stages-completed installation) (get build-stages installation))
                (is-overdue installation-id))
            (let ((stake (unwrap! (map-get? investor-stakes {installation-id: installation-id, investor: tx-sender}) ERR_INSTALLATION_FAILED)))
                (begin
                    (try! (stx-transfer? stake (get project-owner installation) tx-sender))
                    (map-set energy-installations installation-id 
                        (merge installation {
                            stage: STAGE-DISCONTINUED,
                            discontinued: true
                        }))
                    (ok true))
            )
            (ok false)
        )
    )
)

(define-public (reclaim-investment (installation-id uint))
    (begin
        (asserts! (is-valid-installation-id installation-id) ERR_INVALID_INSTALLATION_ID)
        (let ((installation (unwrap! (map-get? energy-installations installation-id) ERR_INSTALLATION_NOT_FOUND)))
            (if (is-eq (get stage installation) STAGE-PLANNING)
                (handle-investor-refund installation-id)
                ERR_INVALID_STAGE
            )
        )
    )
)