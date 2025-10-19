;; title: workout-gear-dust-accumulation-tracker
;; version: 1.0
;; summary: Correlates the pristine condition of exercise equipment with the frequency of 'I'll start tomorrow' declarations
;; description: A comprehensive tracking system for workout equipment usage patterns and dust accumulation metrics

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_EQUIPMENT_NOT_FOUND (err u404))
(define-constant ERR_INVALID_EQUIPMENT_ID (err u400))
(define-constant ERR_EQUIPMENT_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_CONDITION_SCORE (err u422))
(define-constant ERR_INVALID_DUST_LEVEL (err u423))

;; Maximum values for validation
(define-constant MAX_CONDITION_SCORE u100)
(define-constant MAX_DUST_LEVEL u1000)
(define-constant MAX_EXCUSE_COUNT u999999)
(define-constant DEPRECIATION_RATE u5) ;; 5% per time period
(define-constant DUST_ACCUMULATION_RATE u10) ;; Base dust accumulation

;; data vars
(define-data-var equipment-id-nonce uint u0)
(define-data-var total-equipment-registered uint u0)
(define-data-var total-excuses-recorded uint u0)
(define-data-var contract-paused bool false)

;; data maps
(define-map equipment-registry
  uint ;; equipment-id
  {
    owner: principal,
    equipment-type: (string-ascii 50),
    purchase-date: uint,
    last-used: uint,
    condition-score: uint,
    dust-level: uint,
    excuse-count: uint,
    is-active: bool
  }
)

(define-map user-equipment-count
  principal ;; user
  uint ;; count of equipment owned
)

(define-map excuse-history
  { equipment-id: uint, excuse-id: uint }
  {
    excuse-text: (string-ascii 200),
    timestamp: uint,
    creativity-score: uint
  }
)

(define-map equipment-stats
  uint ;; equipment-id
  {
    total-excuses: uint,
    avg-creativity-score: uint,
    days-since-use: uint,
    depreciation-value: uint
  }
)

(define-map user-motivation-metrics
  principal ;; user
  {
    total-equipment: uint,
    avg-condition-score: uint,
    total-excuses: uint,
    motivation-decay-rate: uint,
    last-activity: uint
  }
)

;; public functions

;; Register new workout equipment
(define-public (register-equipment (equipment-type (string-ascii 50)) (purchase-date uint))
  (let (
    (new-equipment-id (+ (var-get equipment-id-nonce) u1))
    (current-block-height stacks-block-height)
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (> (len equipment-type) u0) ERR_INVALID_EQUIPMENT_ID)
    
    (map-insert equipment-registry new-equipment-id
      {
        owner: tx-sender,
        equipment-type: equipment-type,
        purchase-date: purchase-date,
        last-used: current-block-height,
        condition-score: u100, ;; Brand new condition
        dust-level: u0,
        excuse-count: u0,
        is-active: true
      }
    )
    
    ;; Update user equipment count
    (map-set user-equipment-count tx-sender
      (+ (default-to u0 (map-get? user-equipment-count tx-sender)) u1)
    )
    
    ;; Initialize equipment stats
    (map-insert equipment-stats new-equipment-id
      {
        total-excuses: u0,
        avg-creativity-score: u0,
        days-since-use: u0,
        depreciation-value: u0
      }
    )
    
    (var-set equipment-id-nonce new-equipment-id)
    (var-set total-equipment-registered (+ (var-get total-equipment-registered) u1))
    
    (ok new-equipment-id)
  )
)

;; Record equipment usage (resets dust accumulation)
(define-public (record-equipment-use (equipment-id uint))
  (let (
    (equipment (unwrap! (map-get? equipment-registry equipment-id) ERR_EQUIPMENT_NOT_FOUND))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get owner equipment) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active equipment) ERR_EQUIPMENT_NOT_FOUND)
    
    (map-set equipment-registry equipment-id
      (merge equipment {
        last-used: stacks-block-height,
        dust-level: u0,
        condition-score: (if (<= (+ (get condition-score equipment) u5) MAX_CONDITION_SCORE) (+ (get condition-score equipment) u5) MAX_CONDITION_SCORE)
      })
    )
    
    ;; Update user motivation metrics
    (update-user-motivation-metrics tx-sender)
    
    (ok true)
  )
)

;; Record creative excuse for not using equipment
(define-public (record-excuse (equipment-id uint) (excuse-text (string-ascii 200)) (creativity-score uint))
  (let (
    (equipment (unwrap! (map-get? equipment-registry equipment-id) ERR_EQUIPMENT_NOT_FOUND))
    (current-excuse-count (get excuse-count equipment))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get owner equipment) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active equipment) ERR_EQUIPMENT_NOT_FOUND)
    (asserts! (<= creativity-score u100) ERR_INVALID_CONDITION_SCORE)
    (asserts! (> (len excuse-text) u0) ERR_INVALID_EQUIPMENT_ID)
    
    ;; Record excuse in history
    (map-insert excuse-history
      { equipment-id: equipment-id, excuse-id: (+ current-excuse-count u1) }
      {
        excuse-text: excuse-text,
        timestamp: stacks-block-height,
        creativity-score: creativity-score
      }
    )
    
    ;; Update equipment with new excuse count and dust accumulation
    (map-set equipment-registry equipment-id
      (merge equipment {
        excuse-count: (+ current-excuse-count u1),
        dust-level: (if (<= (+ (get dust-level equipment) DUST_ACCUMULATION_RATE) MAX_DUST_LEVEL) (+ (get dust-level equipment) DUST_ACCUMULATION_RATE) MAX_DUST_LEVEL),
        condition-score: (if (>= (- (get condition-score equipment) DEPRECIATION_RATE) u0) (- (get condition-score equipment) DEPRECIATION_RATE) u0)
      })
    )
    
    ;; Update equipment stats
    (update-equipment-stats equipment-id creativity-score)
    
    ;; Update global counter
    (var-set total-excuses-recorded (+ (var-get total-excuses-recorded) u1))
    
    (ok true)
  )
)

;; Calculate motivation decay based on equipment condition
(define-public (calculate-motivation-decay (equipment-id uint))
  (let (
    (equipment (unwrap! (map-get? equipment-registry equipment-id) ERR_EQUIPMENT_NOT_FOUND))
    (days-unused (- stacks-block-height (get last-used equipment)))
    (condition-penalty (* (- u100 (get condition-score equipment)) u2))
    (dust-penalty (/ (get dust-level equipment) u10))
    (excuse-penalty (/ (get excuse-count equipment) u2))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    
    (let (
      (total-decay (+ (+ condition-penalty dust-penalty) excuse-penalty))
      (time-decay (* days-unused u3))
      (final-decay (+ total-decay time-decay))
    )
      (ok (if (<= final-decay u1000) final-decay u1000))
    )
  )
)

;; Deactivate equipment (for broken/sold equipment)
(define-public (deactivate-equipment (equipment-id uint))
  (let (
    (equipment (unwrap! (map-get? equipment-registry equipment-id) ERR_EQUIPMENT_NOT_FOUND))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get owner equipment) tx-sender) ERR_UNAUTHORIZED)
    
    (map-set equipment-registry equipment-id
      (merge equipment { is-active: false })
    )
    
    (ok true)
  )
)

;; read only functions

;; Get equipment details
(define-read-only (get-equipment-info (equipment-id uint))
  (map-get? equipment-registry equipment-id)
)

;; Get user's equipment count
(define-read-only (get-user-equipment-count (user principal))
  (default-to u0 (map-get? user-equipment-count user))
)

;; Get excuse history for equipment
(define-read-only (get-excuse (equipment-id uint) (excuse-id uint))
  (map-get? excuse-history { equipment-id: equipment-id, excuse-id: excuse-id })
)

;; Get equipment statistics
(define-read-only (get-equipment-stats (equipment-id uint))
  (map-get? equipment-stats equipment-id)
)

;; Get user motivation metrics
(define-read-only (get-user-motivation-metrics (user principal))
  (map-get? user-motivation-metrics user)
)

;; Get total contract statistics
(define-read-only (get-contract-stats)
  {
    total-equipment: (var-get total-equipment-registered),
    total-excuses: (var-get total-excuses-recorded),
    is-paused: (var-get contract-paused)
  }
)

;; Check if equipment needs maintenance (high dust, low condition)
(define-read-only (needs-maintenance (equipment-id uint))
  (match (map-get? equipment-registry equipment-id)
    equipment
      (let (
        (dust-level (get dust-level equipment))
        (condition (get condition-score equipment))
      )
        (or (>= dust-level u500) (<= condition u20))
      )
    false
  )
)

;; Calculate equipment depreciation value
(define-read-only (calculate-depreciation (equipment-id uint))
  (match (map-get? equipment-registry equipment-id)
    equipment
      (let (
        (days-owned (- stacks-block-height (get purchase-date equipment)))
        (condition-factor (get condition-score equipment))
        (usage-factor (- stacks-block-height (get last-used equipment)))
      )
        (ok (* (+ days-owned usage-factor) (- u100 condition-factor)))
      )
    ERR_EQUIPMENT_NOT_FOUND
  )
)

;; private functions

;; Update equipment statistics
(define-private (update-equipment-stats (equipment-id uint) (creativity-score uint))
  (match (map-get? equipment-stats equipment-id)
    stats
      (let (
        (new-total-excuses (+ (get total-excuses stats) u1))
        (current-avg (get avg-creativity-score stats))
        (new-avg (/ (+ (* current-avg (get total-excuses stats)) creativity-score) new-total-excuses))
      )
        (map-set equipment-stats equipment-id
          (merge stats {
            total-excuses: new-total-excuses,
            avg-creativity-score: new-avg
          })
        )
        true
      )
    false
  )
)

;; Update user motivation metrics
(define-private (update-user-motivation-metrics (user principal))
  (let (
    (equipment-count (default-to u0 (map-get? user-equipment-count user)))
  )
    (map-set user-motivation-metrics user
      {
        total-equipment: equipment-count,
        avg-condition-score: u0, ;; Simplified for now
        total-excuses: u0, ;; Simplified for now  
        motivation-decay-rate: u0, ;; Simplified for now
        last-activity: stacks-block-height
      }
    )
    true
  )
)

