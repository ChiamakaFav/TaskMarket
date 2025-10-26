;; TaskMarket - Decentralized Task Marketplace on Stacks
;; A permissionless platform connecting requesters with performers using Bitcoin escrow

;; Constants
(define-constant owner-address tx-sender)
(define-constant err-owner-privileges (err u100))
(define-constant err-item-not-found (err u101))
(define-constant err-permission-denied (err u102))
(define-constant err-user-registered (err u103))
(define-constant err-amount-invalid (err u104))
(define-constant err-task-closed (err u105))
(define-constant err-offer-exists (err u106))
(define-constant err-funds-unavailable (err u107))

;; Platform revenue share (2.5% = 250 basis points)
(define-data-var revenue-share-bps uint u250)

;; Sequential identifiers
(define-data-var task-sequence uint u0)
(define-data-var offer-sequence uint u0)

;; Task stage constants
(define-constant STAGE-AVAILABLE u1)
(define-constant STAGE-ASSIGNED u2)
(define-constant STAGE-RESOLVED u3)
(define-constant STAGE-WITHDRAWN u4)

;; Data Maps
(define-map tasks
  uint
  {
    requester: principal,
    task-heading: (string-ascii 100),
    task-description: (string-utf8 500),
    reward-pool: uint,
    held-amount: uint,
    task-stage: uint,
    selected-performer: (optional principal),
    timestamp-created: uint,
    target-completion: uint
  }
)

(define-map offers
  uint
  {
    task-id: uint,
    performer: principal,
    application-message: (string-utf8 500),
    offer-price: uint,
    timestamp-submitted: uint
  }
)

(define-map task-offers
  { task-id: uint, performer: principal }
  uint
)

(define-map performer-profiles
  principal
  {
    handle: (string-ascii 50),
    bio-text: (string-utf8 200),
    tasks-completed: uint,
    cumulative-earnings: uint,
    score: uint
  }
)

;; Read-only functions
(define-read-only (retrieve-task (task-id uint))
  (map-get? tasks task-id)
)

(define-read-only (retrieve-offer (offer-id uint))
  (map-get? offers offer-id)
)

(define-read-only (retrieve-performer-profile (performer principal))
  (map-get? performer-profiles performer)
)

(define-read-only (retrieve-revenue-share)
  (var-get revenue-share-bps)
)

(define-read-only (confirm-offer-exists (task-id uint) (performer principal))
  (is-some (map-get? task-offers { task-id: task-id, performer: performer }))
)

(define-read-only (retrieve-height)
  stacks-block-height
)

;; Public functions

;; Register performer profile
(define-public (register-performer (handle (string-ascii 50)) (bio-text (string-utf8 200)))
  (let
    (
      (profile-exists (map-get? performer-profiles tx-sender))
    )
    (asserts! (is-none profile-exists) err-user-registered)
    (ok (map-set performer-profiles tx-sender {
      handle: handle,
      bio-text: bio-text,
      tasks-completed: u0,
      cumulative-earnings: u0,
      score: u0
    }))
  )
)

;; Post a new task
(define-public (post-task 
  (task-heading (string-ascii 100))
  (task-description (string-utf8 500))
  (reward-pool uint)
  (target-completion uint))
  (let
    (
      (task-id (+ (var-get task-sequence) u1))
    )
    (asserts! (> reward-pool u0) err-amount-invalid)
    
    ;; Lock payment in contract
    (try! (stx-transfer? reward-pool tx-sender (as-contract tx-sender)))
    
    (map-set tasks task-id {
      requester: tx-sender,
      task-heading: task-heading,
      task-description: task-description,
      reward-pool: reward-pool,
      held-amount: reward-pool,
      task-stage: STAGE-AVAILABLE,
      selected-performer: none,
      timestamp-created: stacks-block-height,
      target-completion: target-completion
    })
    
    (var-set task-sequence task-id)
    (ok task-id)
  )
)

;; Submit an offer for a task
(define-public (submit-offer
  (task-id uint)
  (application-message (string-utf8 500))
  (offer-price uint))
  (let
    (
      (task (unwrap! (map-get? tasks task-id) err-item-not-found))
      (offer-id (+ (var-get offer-sequence) u1))
    )
    (asserts! (is-eq (get task-stage task) STAGE-AVAILABLE) err-task-closed)
    (asserts! (not (confirm-offer-exists task-id tx-sender)) err-offer-exists)
    (asserts! (<= offer-price (get reward-pool task)) err-amount-invalid)
    
    (map-set offers offer-id {
      task-id: task-id,
      performer: tx-sender,
      application-message: application-message,
      offer-price: offer-price,
      timestamp-submitted: stacks-block-height
    })
    
    (map-set task-offers 
      { task-id: task-id, performer: tx-sender }
      offer-id
    )
    
    (var-set offer-sequence offer-id)
    (ok offer-id)
  )
)

;; Requester selects performer
(define-public (select-performer (task-id uint) (performer principal))
  (let
    (
      (task (unwrap! (map-get? tasks task-id) err-item-not-found))
    )
    (asserts! (is-eq tx-sender (get requester task)) err-permission-denied)
    (asserts! (is-eq (get task-stage task) STAGE-AVAILABLE) err-task-closed)
    (asserts! (confirm-offer-exists task-id performer) err-item-not-found)
    
    (map-set tasks task-id (merge task {
      task-stage: STAGE-ASSIGNED,
      selected-performer: (some performer)
    }))
    
    (ok true)
  )
)

;; Resolve task and disburse funds
(define-public (resolve-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks task-id) err-item-not-found))
      (performer (unwrap! (get selected-performer task) err-item-not-found))
      (total-held (get held-amount task))
      (platform-cut (/ (* total-held (var-get revenue-share-bps)) u10000))
      (performer-payout (- total-held platform-cut))
      (performer-record (default-to 
        { handle: "", bio-text: u"", tasks-completed: u0, cumulative-earnings: u0, score: u0 }
        (map-get? performer-profiles performer)))
    )
    (asserts! (is-eq tx-sender (get requester task)) err-permission-denied)
    (asserts! (is-eq (get task-stage task) STAGE-ASSIGNED) err-task-closed)
    
    ;; Send payout to performer
    (try! (as-contract (stx-transfer? performer-payout tx-sender performer)))
    
    ;; Send platform cut to owner
    (try! (as-contract (stx-transfer? platform-cut tx-sender owner-address)))
    
    ;; Update task stage
    (map-set tasks task-id (merge task { task-stage: STAGE-RESOLVED }))
    
    ;; Update performer statistics
    (map-set performer-profiles performer (merge performer-record {
      tasks-completed: (+ (get tasks-completed performer-record) u1),
      cumulative-earnings: (+ (get cumulative-earnings performer-record) performer-payout)
    }))
    
    (ok true)
  )
)

;; Withdraw task and return funds
(define-public (withdraw-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks task-id) err-item-not-found))
      (return-amount (get held-amount task))
    )
    (asserts! (is-eq tx-sender (get requester task)) err-permission-denied)
    (asserts! (is-eq (get task-stage task) STAGE-AVAILABLE) err-task-closed)
    
    ;; Return funds to requester
    (try! (as-contract (stx-transfer? return-amount tx-sender (get requester task))))
    
    ;; Update task stage
    (map-set tasks task-id (merge task { 
      task-stage: STAGE-WITHDRAWN,
      held-amount: u0
    }))
    
    (ok true)
  )
)

;; Admin: Adjust platform revenue share
(define-public (adjust-revenue-share (new-share-bps uint))
  (begin
    (asserts! (is-eq tx-sender owner-address) err-owner-privileges)
    (asserts! (<= new-share-bps u1000) err-amount-invalid) ;; Max 10%
    (var-set revenue-share-bps new-share-bps)
    (ok true)
  )
)