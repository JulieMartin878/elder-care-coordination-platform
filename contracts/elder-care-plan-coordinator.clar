;; Elder Care Plan Coordinator Contract
;; Manages comprehensive care plans for elderly individuals including medical appointments,
;; medication schedules, daily activities, and emergency procedures with family and caregiver coordination

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-not-caregiver (err u105))

;; Data Variables
(define-data-var care-plan-counter uint u0)
(define-data-var medication-counter uint u0)
(define-data-var appointment-counter uint u0)
(define-data-var emergency-contact-counter uint u0)

;; Care Plan Status Types
(define-constant status-active u1)
(define-constant status-inactive u2)
(define-constant status-completed u3)

;; Data Maps

;; Care Plans - comprehensive care plan records
(define-map care-plans
  { plan-id: uint }
  {
    elder: principal,
    primary-caregiver: principal,
    created-at: uint,
    status: uint,
    health-conditions: (string-ascii 500),
    dietary-restrictions: (string-ascii 200),
    mobility-level: uint,
    insurance-info: (string-ascii 200)
  }
)

;; Authorized Caregivers - family members and professional caregivers
(define-map caregivers
  { plan-id: uint, caregiver: principal }
  {
    role: (string-ascii 50),
    authorized-at: uint,
    access-level: uint
  }
)

;; Medications - medication schedule and tracking
(define-map medications
  { medication-id: uint }
  {
    plan-id: uint,
    name: (string-ascii 100),
    dosage: (string-ascii 50),
    frequency: (string-ascii 50),
    prescribing-doctor: (string-ascii 100),
    start-date: uint,
    end-date: uint,
    instructions: (string-ascii 300)
  }
)

;; Medication Logs - tracking medication adherence
(define-map medication-logs
  { medication-id: uint, timestamp: uint }
  {
    administered-by: principal,
    administered: bool,
    notes: (string-ascii 200)
  }
)

;; Appointments - medical and other appointments
(define-map appointments
  { appointment-id: uint }
  {
    plan-id: uint,
    appointment-type: (string-ascii 100),
    provider: (string-ascii 150),
    scheduled-time: uint,
    location: (string-ascii 200),
    notes: (string-ascii 300),
    completed: bool,
    transportation-arranged: bool
  }
)

;; Emergency Contacts
(define-map emergency-contacts
  { contact-id: uint }
  {
    plan-id: uint,
    name: (string-ascii 100),
    relationship: (string-ascii 50),
    phone: (string-ascii 20),
    priority: uint
  }
)

;; Daily Activities - tracking daily care activities
(define-map daily-activities
  { plan-id: uint, date: uint, activity-type: (string-ascii 50) }
  {
    completed: bool,
    completed-by: (optional principal),
    notes: (string-ascii 200),
    completion-time: uint
  }
)

;; Health Metrics - vital signs and health monitoring
(define-map health-metrics
  { plan-id: uint, timestamp: uint }
  {
    blood-pressure-systolic: uint,
    blood-pressure-diastolic: uint,
    heart-rate: uint,
    temperature: uint,
    recorded-by: principal,
    notes: (string-ascii 200)
  }
)

;; Read-only functions

(define-read-only (get-care-plan (plan-id uint))
  (map-get? care-plans { plan-id: plan-id })
)

(define-read-only (get-medication (medication-id uint))
  (map-get? medications { medication-id: medication-id })
)

(define-read-only (get-appointment (appointment-id uint))
  (map-get? appointments { appointment-id: appointment-id })
)

(define-read-only (get-emergency-contact (contact-id uint))
  (map-get? emergency-contacts { contact-id: contact-id })
)

(define-read-only (is-authorized-caregiver (plan-id uint) (caregiver principal))
  (is-some (map-get? caregivers { plan-id: plan-id, caregiver: caregiver }))
)

(define-read-only (get-caregiver-info (plan-id uint) (caregiver principal))
  (map-get? caregivers { plan-id: plan-id, caregiver: caregiver })
)

(define-read-only (get-health-metrics (plan-id uint) (timestamp uint))
  (map-get? health-metrics { plan-id: plan-id, timestamp: timestamp })
)

(define-read-only (get-daily-activity (plan-id uint) (date uint) (activity-type (string-ascii 50)))
  (map-get? daily-activities { plan-id: plan-id, date: date, activity-type: activity-type })
)

(define-read-only (get-care-plan-counter)
  (var-get care-plan-counter)
)

;; Public functions

;; Create a new care plan
(define-public (create-care-plan 
  (elder principal)
  (health-conditions (string-ascii 500))
  (dietary-restrictions (string-ascii 200))
  (mobility-level uint)
  (insurance-info (string-ascii 200)))
  (let
    (
      (new-plan-id (+ (var-get care-plan-counter) u1))
    )
    (asserts! (> mobility-level u0) err-invalid-input)
    (map-set care-plans
      { plan-id: new-plan-id }
      {
        elder: elder,
        primary-caregiver: tx-sender,
        created-at: stacks-block-height,
        status: status-active,
        health-conditions: health-conditions,
        dietary-restrictions: dietary-restrictions,
        mobility-level: mobility-level,
        insurance-info: insurance-info
      }
    )
    (map-set caregivers
      { plan-id: new-plan-id, caregiver: tx-sender }
      {
        role: "primary-caregiver",
        authorized-at: stacks-block-height,
        access-level: u10
      }
    )
    (var-set care-plan-counter new-plan-id)
    (ok new-plan-id)
  )
)

;; Add authorized caregiver to care plan
(define-public (add-caregiver
  (plan-id uint)
  (caregiver principal)
  (role (string-ascii 50))
  (access-level uint))
  (let
    (
      (plan (unwrap! (map-get? care-plans { plan-id: plan-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get primary-caregiver plan)) err-unauthorized)
    (asserts! (is-none (map-get? caregivers { plan-id: plan-id, caregiver: caregiver })) err-already-exists)
    (map-set caregivers
      { plan-id: plan-id, caregiver: caregiver }
      {
        role: role,
        authorized-at: stacks-block-height,
        access-level: access-level
      }
    )
    (ok true)
  )
)

;; Add medication to care plan
(define-public (add-medication
  (plan-id uint)
  (name (string-ascii 100))
  (dosage (string-ascii 50))
  (frequency (string-ascii 50))
  (prescribing-doctor (string-ascii 100))
  (start-date uint)
  (end-date uint)
  (instructions (string-ascii 300)))
  (let
    (
      (new-medication-id (+ (var-get medication-counter) u1))
    )
    (asserts! (is-authorized-caregiver plan-id tx-sender) err-not-caregiver)
    (map-set medications
      { medication-id: new-medication-id }
      {
        plan-id: plan-id,
        name: name,
        dosage: dosage,
        frequency: frequency,
        prescribing-doctor: prescribing-doctor,
        start-date: start-date,
        end-date: end-date,
        instructions: instructions
      }
    )
    (var-set medication-counter new-medication-id)
    (ok new-medication-id)
  )
)

;; Log medication administration
(define-public (log-medication
  (medication-id uint)
  (timestamp uint)
  (administered bool)
  (notes (string-ascii 200)))
  (let
    (
      (medication (unwrap! (map-get? medications { medication-id: medication-id }) err-not-found))
      (plan-id (get plan-id medication))
    )
    (asserts! (is-authorized-caregiver plan-id tx-sender) err-not-caregiver)
    (map-set medication-logs
      { medication-id: medication-id, timestamp: timestamp }
      {
        administered-by: tx-sender,
        administered: administered,
        notes: notes
      }
    )
    (ok true)
  )
)

;; Schedule appointment
(define-public (schedule-appointment
  (plan-id uint)
  (appointment-type (string-ascii 100))
  (provider (string-ascii 150))
  (scheduled-time uint)
  (location (string-ascii 200))
  (notes (string-ascii 300))
  (transportation-arranged bool))
  (let
    (
      (new-appointment-id (+ (var-get appointment-counter) u1))
    )
    (asserts! (is-authorized-caregiver plan-id tx-sender) err-not-caregiver)
    (map-set appointments
      { appointment-id: new-appointment-id }
      {
        plan-id: plan-id,
        appointment-type: appointment-type,
        provider: provider,
        scheduled-time: scheduled-time,
        location: location,
        notes: notes,
        completed: false,
        transportation-arranged: transportation-arranged
      }
    )
    (var-set appointment-counter new-appointment-id)
    (ok new-appointment-id)
  )
)

;; Mark appointment as completed
(define-public (complete-appointment (appointment-id uint))
  (let
    (
      (appointment (unwrap! (map-get? appointments { appointment-id: appointment-id }) err-not-found))
      (plan-id (get plan-id appointment))
    )
    (asserts! (is-authorized-caregiver plan-id tx-sender) err-not-caregiver)
    (map-set appointments
      { appointment-id: appointment-id }
      (merge appointment { completed: true })
    )
    (ok true)
  )
)

;; Add emergency contact
(define-public (add-emergency-contact
  (plan-id uint)
  (name (string-ascii 100))
  (relationship (string-ascii 50))
  (phone (string-ascii 20))
  (priority uint))
  (let
    (
      (new-contact-id (+ (var-get emergency-contact-counter) u1))
    )
    (asserts! (is-authorized-caregiver plan-id tx-sender) err-not-caregiver)
    (map-set emergency-contacts
      { contact-id: new-contact-id }
      {
        plan-id: plan-id,
        name: name,
        relationship: relationship,
        phone: phone,
        priority: priority
      }
    )
    (var-set emergency-contact-counter new-contact-id)
    (ok new-contact-id)
  )
)

;; Record health metrics
(define-public (record-health-metrics
  (plan-id uint)
  (timestamp uint)
  (blood-pressure-systolic uint)
  (blood-pressure-diastolic uint)
  (heart-rate uint)
  (temperature uint)
  (notes (string-ascii 200)))
  (begin
    (asserts! (is-authorized-caregiver plan-id tx-sender) err-not-caregiver)
    (map-set health-metrics
      { plan-id: plan-id, timestamp: timestamp }
      {
        blood-pressure-systolic: blood-pressure-systolic,
        blood-pressure-diastolic: blood-pressure-diastolic,
        heart-rate: heart-rate,
        temperature: temperature,
        recorded-by: tx-sender,
        notes: notes
      }
    )
    (ok true)
  )
)

;; Update care plan status
(define-public (update-care-plan-status (plan-id uint) (new-status uint))
  (let
    (
      (plan (unwrap! (map-get? care-plans { plan-id: plan-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get primary-caregiver plan)) err-unauthorized)
    (map-set care-plans
      { plan-id: plan-id }
      (merge plan { status: new-status })
    )
    (ok true)
  )
)

;; title: elder-care-plan-coordinator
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

