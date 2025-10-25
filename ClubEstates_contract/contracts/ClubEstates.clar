;; title: ClubEstates
;; version: 1.0.0
;; summary: Private member-only venues with access control and event hosting
;; description: A smart contract for managing exclusive club venues with membership management,
;; access control, and event hosting capabilities on the Stacks blockchain.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-params (err u104))
(define-constant err-venue-full (err u105))
(define-constant err-event-full (err u106))
(define-constant err-not-member (err u107))
(define-constant err-membership-expired (err u108))
(define-constant err-event-ended (err u109))

;; data vars
(define-data-var venue-nonce uint u0)
(define-data-var event-nonce uint u0)

;; data maps

;; Venue management
(define-map venues
    { venue-id: uint }
    {
        name: (string-ascii 100),
        owner: principal,
        max-members: uint,
        member-count: uint,
        active: bool,
        created-at: uint
    }
)

;; Membership tracking
(define-map memberships
    { venue-id: uint, member: principal }
    {
        active: bool,
        joined-at: uint,
        expires-at: uint,
        tier: (string-ascii 20)
    }
)

;; Event management
(define-map events
    { event-id: uint }
    {
        venue-id: uint,
        name: (string-ascii 100),
        organizer: principal,
        start-time: uint,
        end-time: uint,
        max-attendees: uint,
        attendee-count: uint,
        members-only: bool,
        active: bool
    }
)

;; Event attendance tracking
(define-map event-attendance
    { event-id: uint, attendee: principal }
    {
        registered-at: uint,
        checked-in: bool
    }
)

;; Venue access control lists
(define-map venue-admins
    { venue-id: uint, admin: principal }
    { active: bool }
)

;; public functions

;; Create a new venue
(define-public (create-venue (name (string-ascii 100)) (max-members uint))
    (let
        (
            (venue-id (+ (var-get venue-nonce) u1))
        )
        (asserts! (> max-members u0) err-invalid-params)
        (asserts! (> (len name) u0) err-invalid-params)

        (map-set venues
            { venue-id: venue-id }
            {
                name: name,
                owner: tx-sender,
                max-members: max-members,
                member-count: u0,
                active: true,
                created-at: stacks-block-height
            }
        )

        ;; Owner is automatically an admin
        (map-set venue-admins
            { venue-id: venue-id, admin: tx-sender }
            { active: true }
        )

        (var-set venue-nonce venue-id)
        (ok venue-id)
    )
)

;; Add a member to a venue
(define-public (add-member (venue-id uint) (member principal) (tier (string-ascii 20)) (duration uint))
    (let
        (
            (venue (unwrap! (map-get? venues { venue-id: venue-id }) err-not-found))
        )
        (asserts! (is-venue-admin venue-id tx-sender) err-unauthorized)
        (asserts! (get active venue) err-not-found)
        (asserts! (< (get member-count venue) (get max-members venue)) err-venue-full)
        (asserts! (is-none (get-membership venue-id member)) err-already-exists)

        (map-set memberships
            { venue-id: venue-id, member: member }
            {
                active: true,
                joined-at: stacks-block-height,
                expires-at: (+ stacks-block-height duration),
                tier: tier
            }
        )

        (map-set venues
            { venue-id: venue-id }
            (merge venue { member-count: (+ (get member-count venue) u1) })
        )

        (ok true)
    )
)

;; Remove a member from a venue
(define-public (remove-member (venue-id uint) (member principal))
    (let
        (
            (venue (unwrap! (map-get? venues { venue-id: venue-id }) err-not-found))
            (membership (unwrap! (get-membership venue-id member) err-not-found))
        )
        (asserts! (is-venue-admin venue-id tx-sender) err-unauthorized)
        (asserts! (get active membership) err-not-found)

        (map-set memberships
            { venue-id: venue-id, member: member }
            (merge membership { active: false })
        )

        (map-set venues
            { venue-id: venue-id }
            (merge venue { member-count: (- (get member-count venue) u1) })
        )

        (ok true)
    )
)

;; Add an admin to a venue
(define-public (add-venue-admin (venue-id uint) (admin principal))
    (let
        (
            (venue (unwrap! (map-get? venues { venue-id: venue-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner venue)) err-owner-only)

        (map-set venue-admins
            { venue-id: venue-id, admin: admin }
            { active: true }
        )

        (ok true)
    )
)

;; Create an event
(define-public (create-event
    (venue-id uint)
    (name (string-ascii 100))
    (start-time uint)
    (end-time uint)
    (max-attendees uint)
    (members-only bool))
    (let
        (
            (event-id (+ (var-get event-nonce) u1))
            (venue (unwrap! (map-get? venues { venue-id: venue-id }) err-not-found))
        )
        (asserts! (is-venue-admin venue-id tx-sender) err-unauthorized)
        (asserts! (get active venue) err-not-found)
        (asserts! (> (len name) u0) err-invalid-params)
        (asserts! (> end-time start-time) err-invalid-params)
        (asserts! (> max-attendees u0) err-invalid-params)

        (map-set events
            { event-id: event-id }
            {
                venue-id: venue-id,
                name: name,
                organizer: tx-sender,
                start-time: start-time,
                end-time: end-time,
                max-attendees: max-attendees,
                attendee-count: u0,
                members-only: members-only,
                active: true
            }
        )

        (var-set event-nonce event-id)
        (ok event-id)
    )
)

;; Register for an event
(define-public (register-for-event (event-id uint))
    (let
        (
            (event (unwrap! (map-get? events { event-id: event-id }) err-not-found))
        )
        (asserts! (get active event) err-not-found)
        (asserts! (< (get attendee-count event) (get max-attendees event)) err-event-full)
        (asserts! (is-none (map-get? event-attendance { event-id: event-id, attendee: tx-sender })) err-already-exists)

        ;; Check if event is members-only
        (if (get members-only event)
            (asserts! (is-valid-member (get venue-id event) tx-sender) err-not-member)
            true
        )

        (map-set event-attendance
            { event-id: event-id, attendee: tx-sender }
            {
                registered-at: stacks-block-height,
                checked-in: false
            }
        )

        (map-set events
            { event-id: event-id }
            (merge event { attendee-count: (+ (get attendee-count event) u1) })
        )

        (ok true)
    )
)

;; Check in to an event
(define-public (check-in-event (event-id uint) (attendee principal))
    (let
        (
            (event (unwrap! (map-get? events { event-id: event-id }) err-not-found))
            (attendance (unwrap! (map-get? event-attendance { event-id: event-id, attendee: attendee }) err-not-found))
        )
        (asserts! (is-venue-admin (get venue-id event) tx-sender) err-unauthorized)
        (asserts! (get active event) err-not-found)
        (asserts! (<= stacks-block-height (get end-time event)) err-event-ended)

        (map-set event-attendance
            { event-id: event-id, attendee: attendee }
            (merge attendance { checked-in: true })
        )

        (ok true)
    )
)

;; Cancel an event
(define-public (cancel-event (event-id uint))
    (let
        (
            (event (unwrap! (map-get? events { event-id: event-id }) err-not-found))
        )
        (asserts! (or
            (is-eq tx-sender (get organizer event))
            (is-venue-admin (get venue-id event) tx-sender)
        ) err-unauthorized)

        (map-set events
            { event-id: event-id }
            (merge event { active: false })
        )

        (ok true)
    )
)

;; Deactivate a venue
(define-public (deactivate-venue (venue-id uint))
    (let
        (
            (venue (unwrap! (map-get? venues { venue-id: venue-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner venue)) err-owner-only)

        (map-set venues
            { venue-id: venue-id }
            (merge venue { active: false })
        )

        (ok true)
    )
)

;; read only functions

;; Get venue information
(define-read-only (get-venue (venue-id uint))
    (map-get? venues { venue-id: venue-id })
)

;; Get membership information
(define-read-only (get-membership (venue-id uint) (member principal))
    (map-get? memberships { venue-id: venue-id, member: member })
)

;; Get event information
(define-read-only (get-event (event-id uint))
    (map-get? events { event-id: event-id })
)

;; Get event attendance
(define-read-only (get-attendance (event-id uint) (attendee principal))
    (map-get? event-attendance { event-id: event-id, attendee: attendee })
)

;; Check if a user is a venue admin
(define-read-only (is-venue-admin (venue-id uint) (user principal))
    (default-to false (get active (map-get? venue-admins { venue-id: venue-id, admin: user })))
)

;; Check if a user is a valid member (active and not expired)
(define-read-only (is-valid-member (venue-id uint) (member principal))
    (match (map-get? memberships { venue-id: venue-id, member: member })
        membership (and
            (get active membership)
            (> (get expires-at membership) stacks-block-height)
        )
        false
    )
)

;; Get current venue nonce
(define-read-only (get-venue-nonce)
    (var-get venue-nonce)
)

;; Get current event nonce
(define-read-only (get-event-nonce)
    (var-get event-nonce)
)
