;; Intergenerational Engagement Facilitator Contract
;; Connects elders with community members for social engagement, skill sharing, and mutual support
;; with activity planning and transportation coordination

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-invalid-input (err u204))
(define-constant err-full-capacity (err u205))
(define-constant err-not-participant (err u206))

;; Data Variables
(define-data-var activity-counter uint u0)
(define-data-var volunteer-counter uint u0)
(define-data-var skill-counter uint u0)
(define-data-var event-counter uint u0)

;; Activity Status Types
(define-constant status-planned u1)
(define-constant status-ongoing u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Data Maps

;; Elder Profiles - information about seniors in the program
(define-map elder-profiles
  { elder: principal }
  {
    name: (string-ascii 100),
    interests: (string-ascii 300),
    mobility-level: uint,
    skills-to-share: (string-ascii 300),
    skills-to-learn: (string-ascii 300),
    joined-at: uint,
    active: bool
  }
)

;; Volunteer Profiles - community members offering support
(define-map volunteer-profiles
  { volunteer: principal }
  {
    name: (string-ascii 100),
    skills: (string-ascii 300),
    availability: (string-ascii 200),
    interests: (string-ascii 300),
    has-vehicle: bool,
    joined-at: uint,
    hours-contributed: uint,
    active: bool
  }
)

;; Activities - social activities and events
(define-map activities
  { activity-id: uint }
  {
    title: (string-ascii 150),
    description: (string-ascii 400),
    organizer: principal,
    activity-type: (string-ascii 100),
    scheduled-time: uint,
    duration: uint,
    location: (string-ascii 200),
    max-participants: uint,
    current-participants: uint,
    status: uint,
    transportation-available: bool
  }
)

;; Activity Participants - tracking who joins activities
(define-map activity-participants
  { activity-id: uint, participant: principal }
  {
    role: (string-ascii 50),
    joined-at: uint,
    attended: bool,
    feedback: (string-ascii 300)
  }
)

;; Skill Sharing Sessions - one-on-one or group skill exchange
(define-map skill-sessions
  { session-id: uint }
  {
    skill-name: (string-ascii 100),
    teacher: principal,
    learner: principal,
    scheduled-time: uint,
    duration: uint,
    location: (string-ascii 200),
    status: uint,
    notes: (string-ascii 300),
    completed: bool
  }
)

;; Transportation Requests - coordinating rides for activities
(define-map transportation-requests
  { request-id: uint }
  {
    requester: principal,
    activity-id: uint,
    pickup-location: (string-ascii 200),
    pickup-time: uint,
    volunteer: (optional principal),
    status: (string-ascii 50),
    fulfilled-at: uint
  }
)

;; Community Groups - ongoing social groups
(define-map community-groups
  { group-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 300),
    facilitator: principal,
    meeting-frequency: (string-ascii 100),
    max-members: uint,
    current-members: uint,
    created-at: uint,
    active: bool
  }
)

;; Group Memberships
(define-map group-members
  { group-id: uint, member: principal }
  {
    joined-at: uint,
    role: (string-ascii 50),
    active: bool
  }
)

;; Volunteer Matches - pairing volunteers with elders
(define-map volunteer-matches
  { match-id: uint }
  {
    elder: principal,
    volunteer: principal,
    focus-area: (string-ascii 200),
    matched-at: uint,
    meeting-frequency: (string-ascii 100),
    active: bool
  }
)

;; Technology Training Sessions
(define-map tech-training
  { training-id: uint }
  {
    topic: (string-ascii 150),
    trainer: principal,
    scheduled-time: uint,
    location: (string-ascii 200),
    max-attendees: uint,
    current-attendees: uint,
    difficulty-level: uint,
    equipment-needed: (string-ascii 200)
  }
)

;; Read-only functions

(define-read-only (get-elder-profile (elder principal))
  (map-get? elder-profiles { elder: elder })
)

(define-read-only (get-volunteer-profile (volunteer principal))
  (map-get? volunteer-profiles { volunteer: volunteer })
)

(define-read-only (get-activity (activity-id uint))
  (map-get? activities { activity-id: activity-id })
)

(define-read-only (get-skill-session (session-id uint))
  (map-get? skill-sessions { session-id: session-id })
)

(define-read-only (get-community-group (group-id uint))
  (map-get? community-groups { group-id: group-id })
)

(define-read-only (is-group-member (group-id uint) (member principal))
  (is-some (map-get? group-members { group-id: group-id, member: member }))
)

(define-read-only (is-activity-participant (activity-id uint) (participant principal))
  (is-some (map-get? activity-participants { activity-id: activity-id, participant: participant }))
)

(define-read-only (get-activity-counter)
  (var-get activity-counter)
)

;; Public functions

;; Register as an elder
(define-public (register-elder
  (name (string-ascii 100))
  (interests (string-ascii 300))
  (mobility-level uint)
  (skills-to-share (string-ascii 300))
  (skills-to-learn (string-ascii 300)))
  (begin
    (asserts! (is-none (map-get? elder-profiles { elder: tx-sender })) err-already-exists)
    (map-set elder-profiles
      { elder: tx-sender }
      {
        name: name,
        interests: interests,
        mobility-level: mobility-level,
        skills-to-share: skills-to-share,
        skills-to-learn: skills-to-learn,
        joined-at: stacks-block-height,
        active: true
      }
    )
    (ok true)
  )
)

;; Register as a volunteer
(define-public (register-volunteer
  (name (string-ascii 100))
  (skills (string-ascii 300))
  (availability (string-ascii 200))
  (interests (string-ascii 300))
  (has-vehicle bool))
  (begin
    (asserts! (is-none (map-get? volunteer-profiles { volunteer: tx-sender })) err-already-exists)
    (map-set volunteer-profiles
      { volunteer: tx-sender }
      {
        name: name,
        skills: skills,
        availability: availability,
        interests: interests,
        has-vehicle: has-vehicle,
        joined-at: stacks-block-height,
        hours-contributed: u0,
        active: true
      }
    )
    (ok true)
  )
)

;; Create a new activity
(define-public (create-activity
  (title (string-ascii 150))
  (description (string-ascii 400))
  (activity-type (string-ascii 100))
  (scheduled-time uint)
  (duration uint)
  (location (string-ascii 200))
  (max-participants uint)
  (transportation-available bool))
  (let
    (
      (new-activity-id (+ (var-get activity-counter) u1))
    )
    (asserts! (> max-participants u0) err-invalid-input)
    (map-set activities
      { activity-id: new-activity-id }
      {
        title: title,
        description: description,
        organizer: tx-sender,
        activity-type: activity-type,
        scheduled-time: scheduled-time,
        duration: duration,
        location: location,
        max-participants: max-participants,
        current-participants: u0,
        status: status-planned,
        transportation-available: transportation-available
      }
    )
    (var-set activity-counter new-activity-id)
    (ok new-activity-id)
  )
)

;; Join an activity
(define-public (join-activity (activity-id uint) (role (string-ascii 50)))
  (let
    (
      (activity (unwrap! (map-get? activities { activity-id: activity-id }) err-not-found))
    )
    (asserts! (is-none (map-get? activity-participants { activity-id: activity-id, participant: tx-sender })) err-already-exists)
    (asserts! (< (get current-participants activity) (get max-participants activity)) err-full-capacity)
    (map-set activity-participants
      { activity-id: activity-id, participant: tx-sender }
      {
        role: role,
        joined-at: stacks-block-height,
        attended: false,
        feedback: ""
      }
    )
    (map-set activities
      { activity-id: activity-id }
      (merge activity { current-participants: (+ (get current-participants activity) u1) })
    )
    (ok true)
  )
)

;; Mark activity attendance
(define-public (mark-attendance (activity-id uint) (participant principal))
  (let
    (
      (activity (unwrap! (map-get? activities { activity-id: activity-id }) err-not-found))
      (participation (unwrap! (map-get? activity-participants { activity-id: activity-id, participant: participant }) err-not-participant))
    )
    (asserts! (is-eq tx-sender (get organizer activity)) err-unauthorized)
    (map-set activity-participants
      { activity-id: activity-id, participant: participant }
      (merge participation { attended: true })
    )
    (ok true)
  )
)

;; Schedule skill sharing session
(define-public (schedule-skill-session
  (skill-name (string-ascii 100))
  (learner principal)
  (scheduled-time uint)
  (duration uint)
  (location (string-ascii 200))
  (notes (string-ascii 300)))
  (let
    (
      (new-session-id (+ (var-get skill-counter) u1))
    )
    (map-set skill-sessions
      { session-id: new-session-id }
      {
        skill-name: skill-name,
        teacher: tx-sender,
        learner: learner,
        scheduled-time: scheduled-time,
        duration: duration,
        location: location,
        status: status-planned,
        notes: notes,
        completed: false
      }
    )
    (var-set skill-counter new-session-id)
    (ok new-session-id)
  )
)

;; Complete skill session
(define-public (complete-skill-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? skill-sessions { session-id: session-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get teacher session)) (is-eq tx-sender (get learner session))) err-unauthorized)
    (map-set skill-sessions
      { session-id: session-id }
      (merge session { completed: true, status: status-completed })
    )
    (ok true)
  )
)

;; Create community group
(define-public (create-community-group
  (name (string-ascii 100))
  (description (string-ascii 300))
  (meeting-frequency (string-ascii 100))
  (max-members uint))
  (let
    (
      (new-group-id (+ (var-get event-counter) u1))
    )
    (asserts! (> max-members u0) err-invalid-input)
    (map-set community-groups
      { group-id: new-group-id }
      {
        name: name,
        description: description,
        facilitator: tx-sender,
        meeting-frequency: meeting-frequency,
        max-members: max-members,
        current-members: u1,
        created-at: stacks-block-height,
        active: true
      }
    )
    (map-set group-members
      { group-id: new-group-id, member: tx-sender }
      {
        joined-at: stacks-block-height,
        role: "facilitator",
        active: true
      }
    )
    (var-set event-counter new-group-id)
    (ok new-group-id)
  )
)

;; Join community group
(define-public (join-community-group (group-id uint))
  (let
    (
      (group (unwrap! (map-get? community-groups { group-id: group-id }) err-not-found))
    )
    (asserts! (is-none (map-get? group-members { group-id: group-id, member: tx-sender })) err-already-exists)
    (asserts! (< (get current-members group) (get max-members group)) err-full-capacity)
    (map-set group-members
      { group-id: group-id, member: tx-sender }
      {
        joined-at: stacks-block-height,
        role: "member",
        active: true
      }
    )
    (map-set community-groups
      { group-id: group-id }
      (merge group { current-members: (+ (get current-members group) u1) })
    )
    (ok true)
  )
)

;; Update volunteer hours
(define-public (update-volunteer-hours (volunteer principal) (hours uint))
  (let
    (
      (profile (unwrap! (map-get? volunteer-profiles { volunteer: volunteer }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set volunteer-profiles
      { volunteer: volunteer }
      (merge profile { hours-contributed: (+ (get hours-contributed profile) hours) })
    )
    (ok true)
  )
)

;; Update activity status
(define-public (update-activity-status (activity-id uint) (new-status uint))
  (let
    (
      (activity (unwrap! (map-get? activities { activity-id: activity-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get organizer activity)) err-unauthorized)
    (map-set activities
      { activity-id: activity-id }
      (merge activity { status: new-status })
    )
    (ok true)
  )
)

;; title: intergenerational-engagement-facilitator
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

