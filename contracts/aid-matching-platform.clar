;; Humanitarian Aid Matching Platform
;; A decentralized system for connecting donors with verified aid requests

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-request-inactive (err u105))
(define-constant err-org-not-verified (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-invalid-status (err u108))
(define-constant err-target-reached (err u109))
(define-constant err-invalid-urgency (err u110))

;; Data Variables
(define-data-var organization-counter uint u0)
(define-data-var request-counter uint u0)
(define-data-var donation-counter uint u0)
(define-data-var total-organizations uint u0)
(define-data-var total-requests uint u0)
(define-data-var total-donations uint u0)
(define-data-var total-funds-distributed uint u0)

;; Organization Status
(define-constant status-pending u0)
(define-constant status-verified u1)
(define-constant status-suspended u2)

;; Request Status
(define-constant request-active u1)
(define-constant request-fulfilled u2)
(define-constant request-cancelled u3)
(define-constant request-in-progress u4)

;; Urgency Levels
(define-constant urgency-low u1)
(define-constant urgency-medium u2)
(define-constant urgency-high u3)
(define-constant urgency-critical u4)

;; Data Maps
(define-map organizations
    { org-id: uint }
    {
        name: (string-ascii 100),
        wallet: principal,
        status: uint,
        verified-at: uint,
        registered-at: uint,
        total-requests: uint,
        total-received: uint,
        description: (string-utf8 500)
    }
)

(define-map organization-by-wallet
    { wallet: principal }
    { org-id: uint }
)

(define-map aid-requests
    { request-id: uint }
    {
        org-id: uint,
        title: (string-utf8 200),
        description: (string-utf8 1000),
        category: (string-ascii 50),
        target-amount: uint,
        current-amount: uint,
        location: (string-ascii 100),
        urgency: uint,
        status: uint,
        created-at: uint,
        updated-at: uint,
        beneficiary-count: uint,
        fulfillment-deadline: uint
    }
)

(define-map donations
    { donation-id: uint }
    {
        donor: principal,
        request-id: uint,
        org-id: uint,
        amount: uint,
        timestamp: uint,
        message: (string-utf8 200)
    }
)

(define-map donor-stats
    { donor: principal }
    {
        total-donated: uint,
        donation-count: uint,
        last-donation: uint
    }
)

(define-map request-donations
    { request-id: uint, donor: principal }
    { total-amount: uint, donation-count: uint }
)

(define-map moderators
    { moderator: principal }
    { active: bool, assigned-at: uint }
)

;; Private Functions
(define-private (is-moderator (account principal))
    (default-to false (get active (map-get? moderators { moderator: account })))
)

(define-private (is-valid-urgency (urgency-level uint))
    (and 
        (>= urgency-level urgency-low)
        (<= urgency-level urgency-critical)
    )
)

(define-private (is-request-active (request-id uint))
    (match (map-get? aid-requests { request-id: request-id })
        request-data (is-eq (get status request-data) request-active)
        false
    )
)

(define-private (calculate-fulfillment-percentage (current uint) (target uint))
    (if (is-eq target u0)
        u0
        (/ (* current u100) target)
    )
)

(define-private (update-org-stats (org-id uint) (amount uint))
    (match (map-get? organizations { org-id: org-id })
        org-data 
        (map-set organizations
            { org-id: org-id }
            (merge org-data { 
                total-received: (+ (get total-received org-data) amount)
            })
        )
        false
    )
)

;; Public Functions

;; Register new organization
(define-public (register-organization (name (string-ascii 100)) (description (string-utf8 500)))
    (let
        (
            (org-id (+ (var-get organization-counter) u1))
            (existing-org (map-get? organization-by-wallet { wallet: tx-sender }))
        )
        (asserts! (is-none existing-org) err-already-exists)
        (asserts! (> (len name) u0) err-invalid-amount)
        
        (map-set organizations
            { org-id: org-id }
            {
                name: name,
                wallet: tx-sender,
                status: status-pending,
                verified-at: u0,
                registered-at: stacks-block-height,
                total-requests: u0,
                total-received: u0,
                description: description
            }
        )
        
        (map-set organization-by-wallet
            { wallet: tx-sender }
            { org-id: org-id }
        )
        
        (var-set organization-counter org-id)
        (var-set total-organizations (+ (var-get total-organizations) u1))
        
        (ok org-id)
    )
)

;; Verify organization (moderator only)
(define-public (verify-organization (org-id uint))
    (let
        (
            (org-data (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-moderator tx-sender)) err-unauthorized)
        (asserts! (is-eq (get status org-data) status-pending) err-invalid-status)
        
        (map-set organizations
            { org-id: org-id }
            (merge org-data { 
                status: status-verified,
                verified-at: stacks-block-height
            })
        )
        
        (ok true)
    )
)

;; Create aid request
(define-public (create-aid-request 
    (title (string-utf8 200))
    (description (string-utf8 1000))
    (category (string-ascii 50))
    (target-amount uint)
    (location (string-ascii 100))
    (urgency uint)
    (beneficiary-count uint)
    (deadline uint))
    (let
        (
            (request-id (+ (var-get request-counter) u1))
            (org-lookup (unwrap! (map-get? organization-by-wallet { wallet: tx-sender }) err-not-found))
            (org-id (get org-id org-lookup))
            (org-data (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
        )
        (asserts! (is-eq (get status org-data) status-verified) err-org-not-verified)
        (asserts! (> target-amount u0) err-invalid-amount)
        (asserts! (is-valid-urgency urgency) err-invalid-urgency)
        (asserts! (> (len title) u0) err-invalid-amount)
        (asserts! (> deadline stacks-block-height) err-invalid-amount)
        
        (map-set aid-requests
            { request-id: request-id }
            {
                org-id: org-id,
                title: title,
                description: description,
                category: category,
                target-amount: target-amount,
                current-amount: u0,
                location: location,
                urgency: urgency,
                status: request-active,
                created-at: stacks-block-height,
                updated-at: stacks-block-height,
                beneficiary-count: beneficiary-count,
                fulfillment-deadline: deadline
            }
        )
        
        (map-set organizations
            { org-id: org-id }
            (merge org-data { 
                total-requests: (+ (get total-requests org-data) u1)
            })
        )
        
        (var-set request-counter request-id)
        (var-set total-requests (+ (var-get total-requests) u1))
        
        (ok request-id)
    )
)

;; Contribute to aid request
(define-public (contribute-to-request (request-id uint) (amount uint) (message (string-utf8 200)))
    (let
        (
            (request-data (unwrap! (map-get? aid-requests { request-id: request-id }) err-not-found))
            (org-id (get org-id request-data))
            (org-data (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
            (donation-id (+ (var-get donation-counter) u1))
            (new-amount (+ (get current-amount request-data) amount))
            (existing-donor-request (default-to 
                { total-amount: u0, donation-count: u0 }
                (map-get? request-donations { request-id: request-id, donor: tx-sender })
            ))
            (existing-donor-stats (default-to
                { total-donated: u0, donation-count: u0, last-donation: u0 }
                (map-get? donor-stats { donor: tx-sender })
            ))
        )
        (asserts! (is-eq (get status request-data) request-active) err-request-inactive)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= new-amount (get target-amount request-data)) err-target-reached)
        (asserts! (> (get fulfillment-deadline request-data) stacks-block-height) err-request-inactive)
        
        (try! (stx-transfer? amount tx-sender (get wallet org-data)))
        
        (map-set donations
            { donation-id: donation-id }
            {
                donor: tx-sender,
                request-id: request-id,
                org-id: org-id,
                amount: amount,
                timestamp: stacks-block-height,
                message: message
            }
        )
        
        (map-set aid-requests
            { request-id: request-id }
            (merge request-data { 
                current-amount: new-amount,
                updated-at: stacks-block-height,
                status: (if (is-eq new-amount (get target-amount request-data))
                    request-fulfilled
                    request-in-progress
                )
            })
        )
        
        (map-set request-donations
            { request-id: request-id, donor: tx-sender }
            {
                total-amount: (+ (get total-amount existing-donor-request) amount),
                donation-count: (+ (get donation-count existing-donor-request) u1)
            }
        )
        
        (map-set donor-stats
            { donor: tx-sender }
            {
                total-donated: (+ (get total-donated existing-donor-stats) amount),
                donation-count: (+ (get donation-count existing-donor-stats) u1),
                last-donation: stacks-block-height
            }
        )
        
        (update-org-stats org-id amount)
        (var-set donation-counter donation-id)
        (var-set total-donations (+ (var-get total-donations) u1))
        (var-set total-funds-distributed (+ (var-get total-funds-distributed) amount))
        
        (ok donation-id)
    )
)

;; Update request status
(define-public (update-request-status (request-id uint) (new-status uint))
    (let
        (
            (request-data (unwrap! (map-get? aid-requests { request-id: request-id }) err-not-found))
            (org-lookup (unwrap! (map-get? organization-by-wallet { wallet: tx-sender }) err-unauthorized))
            (org-id (get org-id org-lookup))
        )
        (asserts! (is-eq (get org-id request-data) org-id) err-unauthorized)
        (asserts! (or 
            (is-eq new-status request-active)
            (is-eq new-status request-fulfilled)
            (is-eq new-status request-cancelled)
            (is-eq new-status request-in-progress)
        ) err-invalid-status)
        
        (map-set aid-requests
            { request-id: request-id }
            (merge request-data { 
                status: new-status,
                updated-at: stacks-block-height
            })
        )
        
        (ok true)
    )
)

;; Add moderator (owner only)
(define-public (add-moderator (moderator-address principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set moderators
            { moderator: moderator-address }
            { active: true, assigned-at: stacks-block-height }
        )
        (ok true)
    )
)

;; Suspend organization (moderator only)
(define-public (suspend-organization (org-id uint))
    (let
        (
            (org-data (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-moderator tx-sender)) err-unauthorized)
        
        (map-set organizations
            { org-id: org-id }
            (merge org-data { status: status-suspended })
        )
        
        (ok true)
    )
)

;; Read-Only Functions

;; Get organization details
(define-read-only (get-organization (org-id uint))
    (ok (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
)

;; Get organization by wallet
(define-read-only (get-organization-by-wallet (wallet principal))
    (match (map-get? organization-by-wallet { wallet: wallet })
        org-lookup (ok (unwrap! (map-get? organizations { org-id: (get org-id org-lookup) }) err-not-found))
        err-not-found
    )
)

;; Get aid request details
(define-read-only (get-request (request-id uint))
    (ok (unwrap! (map-get? aid-requests { request-id: request-id }) err-not-found))
)

;; Get donation details
(define-read-only (get-donation (donation-id uint))
    (ok (unwrap! (map-get? donations { donation-id: donation-id }) err-not-found))
)

;; Get donor statistics
(define-read-only (get-donor-stats (donor principal))
    (ok (default-to
        { total-donated: u0, donation-count: u0, last-donation: u0 }
        (map-get? donor-stats { donor: donor })
    ))
)

;; Get donor contributions to specific request
(define-read-only (get-donor-request-contributions (request-id uint) (donor principal))
    (ok (default-to
        { total-amount: u0, donation-count: u0 }
        (map-get? request-donations { request-id: request-id, donor: donor })
    ))
)

;; Get request fulfillment percentage
(define-read-only (get-request-fulfillment (request-id uint))
    (match (map-get? aid-requests { request-id: request-id })
        request-data 
        (ok (calculate-fulfillment-percentage 
            (get current-amount request-data)
            (get target-amount request-data)
        ))
        err-not-found
    )
)

;; Get platform statistics
(define-read-only (get-platform-stats)
    (ok {
        total-organizations: (var-get total-organizations),
        total-requests: (var-get total-requests),
        total-donations: (var-get total-donations),
        total-funds-distributed: (var-get total-funds-distributed)
    })
)

;; Check if organization is verified
(define-read-only (is-organization-verified (org-id uint))
    (match (map-get? organizations { org-id: org-id })
        org-data (ok (is-eq (get status org-data) status-verified))
        err-not-found
    )
)

;; Get current counters
(define-read-only (get-counters)
    (ok {
        organizations: (var-get organization-counter),
        requests: (var-get request-counter),
        donations: (var-get donation-counter)
    })
)

;; Check if address is moderator
(define-read-only (check-moderator (address principal))
    (ok (is-moderator address))
)

