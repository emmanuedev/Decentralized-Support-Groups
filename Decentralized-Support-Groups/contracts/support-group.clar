;; Decentralized Anonymous Support Groups Contract
;; Privacy-preserving peer support platform on Stacks blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-group-full (err u105))
(define-constant err-not-member (err u106))
(define-constant err-message-too-long (err u107))

;; Data Variables
(define-data-var next-group-id uint u1)
(define-data-var next-message-id uint u1)
(define-data-var platform-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var max-group-size uint u50)
(define-data-var max-message-length uint u500)

;; Data Maps
(define-map support-groups 
  { group-id: uint }
  {
    name: (string-utf8 100),
    description: (string-utf8 300),
    category: (string-utf8 50),
    creator: principal,
    member-count: uint,
    is-private: bool,
    created-at: uint,
    is-active: bool
  }
)

(define-map group-members
  { group-id: uint, member: principal }
  {
    joined-at: uint,
    anonymous-id: (string-utf8 20),
    reputation: uint,
    is-moderator: bool
  }
)

(define-map support-messages
  { message-id: uint }
  {
    group-id: uint,
    sender: principal,
    content-hash: (buff 32), ;; SHA256 hash for privacy
    timestamp: uint,
    support-count: uint,
    is-anonymous: bool
  }
)

(define-map message-support
  { message-id: uint, supporter: principal }
  { supported-at: uint }
)

(define-map user-profiles
  { user: principal }
  {
    anonymous-name: (string-utf8 20),
    total-groups: uint,
    reputation-score: uint,
    created-at: uint,
    is-verified: bool
  }
)

;; Group Management Functions
(define-public (create-support-group 
  (name (string-utf8 100))
  (description (string-utf8 300))
  (category (string-utf8 50))
  (is-private bool))
  (let ((group-id (var-get next-group-id)))
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (> (len category) u0) err-invalid-input)
    
    ;; Create group
    (map-set support-groups
      { group-id: group-id }
      {
        name: name,
        description: description,
        category: category,
        creator: tx-sender,
        member-count: u1,
        is-private: is-private,
        created-at: stacks-block-height,
        is-active: true
      }
    )
    
    ;; Add creator as first member and moderator
    (map-set group-members
      { group-id: group-id, member: tx-sender }
      {
        joined-at: stacks-block-height,
        anonymous-id: "creator",
        reputation: u10,
        is-moderator: true
      }
    )
    
    ;; Update user profile
    (update-user-stats tx-sender u1)
    
    ;; Increment group ID counter
    (var-set next-group-id (+ group-id u1))
    
    (ok group-id)
  )
)

(define-public (join-support-group (group-id uint) (anonymous-id (string-utf8 20)))
  (let ((group-info (unwrap! (map-get? support-groups { group-id: group-id }) err-not-found)))
    (asserts! (get is-active group-info) err-not-found)
    (asserts! (< (get member-count group-info) (var-get max-group-size)) err-group-full)
    (asserts! (is-none (map-get? group-members { group-id: group-id, member: tx-sender })) err-already-exists)
    (asserts! (> (len anonymous-id) u0) err-invalid-input)
    
    ;; Add member to group
    (map-set group-members
      { group-id: group-id, member: tx-sender }
      {
        joined-at: stacks-block-height,
        anonymous-id: anonymous-id,
        reputation: u0,
        is-moderator: false
      }
    )
    
    ;; Update group member count
    (map-set support-groups
      { group-id: group-id }
      (merge group-info { member-count: (+ (get member-count group-info) u1) })
    )
    
    ;; Update user profile
    (update-user-stats tx-sender u1)
    
    (ok true)
  )
)

;; Messaging Functions
(define-public (post-message 
  (group-id uint)
  (content-hash (buff 32))
  (is-anonymous bool))
  (let ((message-id (var-get next-message-id))
        (member-info (unwrap! (map-get? group-members { group-id: group-id, member: tx-sender }) err-not-member)))
    
    ;; Verify group membership
    (asserts! (is-some (map-get? support-groups { group-id: group-id })) err-not-found)
    
    ;; Create message
    (map-set support-messages
      { message-id: message-id }
      {
        group-id: group-id,
        sender: tx-sender,
        content-hash: content-hash,
        timestamp: stacks-block-height,
        support-count: u0,
        is-anonymous: is-anonymous
      }
    )
    
    ;; Increment message ID counter
    (var-set next-message-id (+ message-id u1))
    
    (ok message-id)
  )
)

(define-public (support-message (message-id uint))
  (let ((message-info (unwrap! (map-get? support-messages { message-id: message-id }) err-not-found)))
    (asserts! (is-none (map-get? message-support { message-id: message-id, supporter: tx-sender })) err-already-exists)
    (asserts! (is-some (map-get? group-members { group-id: (get group-id message-info), member: tx-sender })) err-not-member)
    
    ;; Record support
    (map-set message-support
      { message-id: message-id, supporter: tx-sender }
      { supported-at: stacks-block-height }
    )
    
    ;; Update support count
    (map-set support-messages
      { message-id: message-id }
      (merge message-info { support-count: (+ (get support-count message-info) u1) })
    )
    
    ;; Increase sender's reputation
    (increase-reputation (get sender message-info))
    
    (ok true)
  )
)

;; Reputation System
(define-private (increase-reputation (user principal))
  (let ((current-rep (default-to u0 (get reputation (map-get? user-profiles { user: user })))))
    (update-user-profile user (+ current-rep u1))
  )
)

(define-private (update-user-stats (user principal) (group-increment uint))
  (let ((profile (default-to 
    { anonymous-name: "", total-groups: u0, reputation-score: u0, created-at: stacks-block-height, is-verified: false }
    (map-get? user-profiles { user: user }))))
    (map-set user-profiles
      { user: user }
      (merge profile { total-groups: (+ (get total-groups profile) group-increment) })
    )
  )
)

(define-private (update-user-profile (user principal) (new-reputation uint))
  (let ((profile (default-to 
    { anonymous-name: "", total-groups: u0, reputation-score: u0, created-at: stacks-block-height, is-verified: false }
    (map-get? user-profiles { user: user }))))
    (map-set user-profiles
      { user: user }
      (merge profile { reputation-score: new-reputation })
    )
  )
)

;; Moderation Functions
(define-public (deactivate-group (group-id uint))
  (let ((group-info (unwrap! (map-get? support-groups { group-id: group-id }) err-not-found))
        (member-info (unwrap! (map-get? group-members { group-id: group-id, member: tx-sender }) err-unauthorized)))
    
    (asserts! (get is-moderator member-info) err-unauthorized)
    
    (map-set support-groups
      { group-id: group-id }
      (merge group-info { is-active: false })
    )
    
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-group-info (group-id uint))
  (map-get? support-groups { group-id: group-id })
)

(define-read-only (get-member-info (group-id uint) (member principal))
  (map-get? group-members { group-id: group-id, member: member })
)

(define-read-only (get-message-info (message-id uint))
  (map-get? support-messages { message-id: message-id })
)

(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

(define-read-only (is-group-member (group-id uint) (user principal))
  (is-some (map-get? group-members { group-id: group-id, member: user }))
)

(define-read-only (get-support-status (message-id uint) (user principal))
  (is-some (map-get? message-support { message-id: message-id, supporter: user }))
)

;; Admin Functions
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-fee new-fee)
    (ok true)
  )
)

(define-public (set-max-group-size (new-size uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-size u0) err-invalid-input)
    (var-set max-group-size new-size)
    (ok true)
  )
)

;; Emergency pause function
(define-public (emergency-pause (group-id uint))
  (let ((group-info (unwrap! (map-get? support-groups { group-id: group-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set support-groups
      { group-id: group-id }
      (merge group-info { is-active: false })
    )
    
    (ok true)
  )
)