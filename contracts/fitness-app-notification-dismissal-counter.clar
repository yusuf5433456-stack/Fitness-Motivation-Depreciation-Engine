;; title: fitness-app-notification-dismissal-counter
;; version: 1.0
;; summary: Archives the creative excuses generated in response to 'You haven't logged a workout this week' reminders
;; description: A comprehensive system for tracking fitness app notification patterns and dismissal behavior analysis

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_NOTIFICATION_NOT_FOUND (err u404))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_APP_NOT_REGISTERED (err u405))
(define-constant ERR_INVALID_CREATIVITY_SCORE (err u422))
(define-constant ERR_DUPLICATE_NOTIFICATION (err u409))

;; Notification type constants
(define-constant NOTIFICATION_TYPE_DAILY "daily-reminder")
(define-constant NOTIFICATION_TYPE_WEEKLY "weekly-summary")
(define-constant NOTIFICATION_TYPE_STREAK "streak-broken")
(define-constant NOTIFICATION_TYPE_GOAL "goal-missed")
(define-constant NOTIFICATION_TYPE_MOTIVATIONAL "motivational-quote")

;; Excuse categories
(define-constant EXCUSE_CATEGORY_TIME "time-related")
(define-constant EXCUSE_CATEGORY_WEATHER "weather-related")
(define-constant EXCUSE_CATEGORY_HEALTH "health-related")
(define-constant EXCUSE_CATEGORY_WORK "work-related")
(define-constant EXCUSE_CATEGORY_CREATIVE "creative-deflection")
(define-constant EXCUSE_CATEGORY_TECHNICAL "technical-issues")

;; Scoring constants
(define-constant MAX_CREATIVITY_SCORE u100)
(define-constant DISMISSAL_DECAY_RATE u3)
(define-constant ENGAGEMENT_BOOST u5)
(define-constant STREAK_MULTIPLIER u2)

;; data vars
(define-data-var notification-id-nonce uint u0)
(define-data-var total-notifications-sent uint u0)
(define-data-var total-dismissals-recorded uint u0)
(define-data-var total-registered-apps uint u0)
(define-data-var contract-active bool true)

;; data maps
(define-map fitness-apps
  (string-ascii 50) ;; app-name
  {
    registered-by: principal,
    registration-date: uint,
    total-notifications: uint,
    total-dismissals: uint,
    avg-dismissal-time: uint,
    is-active: bool
  }
)

(define-map notifications
  uint ;; notification-id
  {
    user: principal,
    app-name: (string-ascii 50),
    notification-type: (string-ascii 50),
    notification-text: (string-ascii 200),
    sent-timestamp: uint,
    dismissal-timestamp: (optional uint),
    dismissal-delay: (optional uint),
    excuse-provided: (optional (string-ascii 200)),
    excuse-category: (optional (string-ascii 50)),
    creativity-score: (optional uint),
    is-dismissed: bool
  }
)

(define-map user-dismissal-patterns
  principal ;; user
  {
    total-notifications-received: uint,
    total-dismissals: uint,
    avg-dismissal-delay: uint,
    favorite-excuse-category: (string-ascii 50),
    avg-creativity-score: uint,
    dismissal-streak: uint,
    last-notification: uint
  }
)

(define-map excuse-analytics
  (string-ascii 200) ;; excuse-text
  {
    usage-count: uint,
    avg-creativity-score: uint,
    first-used: uint,
    last-used: uint,
    most-common-app: (string-ascii 50)
  }
)

(define-map app-user-stats
  { app-name: (string-ascii 50), user: principal }
  {
    notifications-received: uint,
    notifications-dismissed: uint,
    avg-response-time: uint,
    most-creative-excuse: (string-ascii 200),
    motivation-decay-score: uint
  }
)

(define-map daily-dismissal-counts
  uint ;; day (block-height / 144 for daily approximation)
  {
    total-notifications: uint,
    total-dismissals: uint,
    top-excuse-category: (string-ascii 50),
    peak-dismissal-hour: uint
  }
)

;; public functions

;; Register a fitness app for notification tracking
(define-public (register-fitness-app (app-name (string-ascii 50)))
  (begin
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (> (len app-name) u0) ERR_INVALID_INPUT)
    (asserts! (is-none (map-get? fitness-apps app-name)) ERR_DUPLICATE_NOTIFICATION)
    
    (map-insert fitness-apps app-name
      {
        registered-by: tx-sender,
        registration-date: stacks-block-height,
        total-notifications: u0,
        total-dismissals: u0,
        avg-dismissal-time: u0,
        is-active: true
      }
    )
    
    (var-set total-registered-apps (+ (var-get total-registered-apps) u1))
    
    (ok app-name)
  )
)

;; Log a fitness notification sent to user
(define-public (log-notification (app-name (string-ascii 50)) (notification-type (string-ascii 50)) (notification-text (string-ascii 200)))
  (let (
    (new-notification-id (+ (var-get notification-id-nonce) u1))
  )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? fitness-apps app-name)) ERR_APP_NOT_REGISTERED)
    (asserts! (> (len notification-text) u0) ERR_INVALID_INPUT)
    
    ;; Create notification record
    (map-insert notifications new-notification-id
      {
        user: tx-sender,
        app-name: app-name,
        notification-type: notification-type,
        notification-text: notification-text,
        sent-timestamp: stacks-block-height,
        dismissal-timestamp: none,
        dismissal-delay: none,
        excuse-provided: none,
        excuse-category: none,
        creativity-score: none,
        is-dismissed: false
      }
    )
    
    ;; Update app statistics
    (update-app-notification-count app-name)
    
    ;; Update user pattern tracking
    (update-user-notification-count tx-sender)
    
    (var-set notification-id-nonce new-notification-id)
    (var-set total-notifications-sent (+ (var-get total-notifications-sent) u1))
    
    (ok new-notification-id)
  )
)

;; Dismiss a notification with an excuse
(define-public (dismiss-notification (notification-id uint) (excuse-text (string-ascii 200)) (excuse-category (string-ascii 50)) (creativity-score uint))
  (let (
    (notification (unwrap! (map-get? notifications notification-id) ERR_NOTIFICATION_NOT_FOUND))
    (dismissal-delay (- stacks-block-height (get sent-timestamp notification)))
  )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get user notification) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get is-dismissed notification)) ERR_DUPLICATE_NOTIFICATION)
    (asserts! (<= creativity-score MAX_CREATIVITY_SCORE) ERR_INVALID_CREATIVITY_SCORE)
    (asserts! (> (len excuse-text) u0) ERR_INVALID_INPUT)
    
    ;; Update notification with dismissal details
    (map-set notifications notification-id
      (merge notification {
        dismissal-timestamp: (some stacks-block-height),
        dismissal-delay: (some dismissal-delay),
        excuse-provided: (some excuse-text),
        excuse-category: (some excuse-category),
        creativity-score: (some creativity-score),
        is-dismissed: true
      })
    )
    
    ;; Update excuse analytics
    (update-excuse-analytics excuse-text creativity-score (get app-name notification))
    
    ;; Update user dismissal patterns
    (update-user-dismissal-patterns tx-sender dismissal-delay excuse-category creativity-score)
    
    ;; Update app dismissal statistics
    (update-app-dismissal-stats (get app-name notification) dismissal-delay)
    
    ;; Update daily statistics
    (update-daily-dismissal-stats excuse-category)
    
    (var-set total-dismissals-recorded (+ (var-get total-dismissals-recorded) u1))
    
    (ok true)
  )
)

;; Calculate user motivation decay based on dismissal patterns
(define-public (calculate-user-motivation-decay (user principal))
  (match (map-get? user-dismissal-patterns user)
    patterns
      (let (
        (dismissal-rate (/ (* (get total-dismissals patterns) u100) (if (>= (get total-notifications-received patterns) u1) (get total-notifications-received patterns) u1)))
        (avg-delay-penalty (/ (get avg-dismissal-delay patterns) u10))
        (creativity-bonus (/ (get avg-creativity-score patterns) u10))
        (streak-penalty (* (get dismissal-streak patterns) STREAK_MULTIPLIER))
      )
        (let (
          (total-decay (+ (+ dismissal-rate avg-delay-penalty) streak-penalty))
          (final-score (if (>= (- total-decay creativity-bonus) u0) (- total-decay creativity-bonus) u0))
        )
          (ok (if (<= final-score u100) final-score u100))
        )
      )
    ERR_NOTIFICATION_NOT_FOUND
  )
)

;; Get app performance metrics
(define-public (get-app-performance (app-name (string-ascii 50)))
  (match (map-get? fitness-apps app-name)
    app-data
      (let (
        (dismissal-rate (if (> (get total-notifications app-data) u0)
          (/ (* (get total-dismissals app-data) u100) (get total-notifications app-data))
          u0
        ))
      )
        (ok {
          total-notifications: (get total-notifications app-data),
          total-dismissals: (get total-dismissals app-data),
          dismissal-rate: dismissal-rate,
          avg-dismissal-time: (get avg-dismissal-time app-data),
          is-active: (get is-active app-data)
        })
      )
    ERR_APP_NOT_REGISTERED
  )
)

;; read only functions

;; Get notification details
(define-read-only (get-notification-info (notification-id uint))
  (map-get? notifications notification-id)
)

;; Get user dismissal patterns
(define-read-only (get-user-patterns (user principal))
  (map-get? user-dismissal-patterns user)
)

;; Get excuse analytics
(define-read-only (get-excuse-analytics (excuse-text (string-ascii 200)))
  (map-get? excuse-analytics excuse-text)
)

;; Get fitness app info
(define-read-only (get-app-info (app-name (string-ascii 50)))
  (map-get? fitness-apps app-name)
)

;; Get user stats for specific app
(define-read-only (get-user-app-stats (app-name (string-ascii 50)) (user principal))
  (map-get? app-user-stats { app-name: app-name, user: user })
)

;; Get daily dismissal statistics
(define-read-only (get-daily-stats (day uint))
  (map-get? daily-dismissal-counts day)
)

;; Get contract statistics
(define-read-only (get-contract-statistics)
  {
    total-apps: (var-get total-registered-apps),
    total-notifications: (var-get total-notifications-sent),
    total-dismissals: (var-get total-dismissals-recorded),
    is-active: (var-get contract-active)
  }
)

;; Calculate overall dismissal rate
(define-read-only (get-overall-dismissal-rate)
  (if (> (var-get total-notifications-sent) u0)
    (/ (* (var-get total-dismissals-recorded) u100) (var-get total-notifications-sent))
    u0
  )
)

;; Get top excuse categories (simplified version)
(define-read-only (get-excuse-category-stats (category (string-ascii 50)))
  ;; This would require more complex aggregation in a real implementation
  (ok "Category stats would be calculated here")
)

;; private functions

;; Update app notification count
(define-private (update-app-notification-count (app-name (string-ascii 50)))
  (match (map-get? fitness-apps app-name)
    app-data
      (map-set fitness-apps app-name
        (merge app-data {
          total-notifications: (+ (get total-notifications app-data) u1)
        })
      )
    false
  )
)

;; Update user notification count
(define-private (update-user-notification-count (user principal))
  (match (map-get? user-dismissal-patterns user)
    patterns
      (map-set user-dismissal-patterns user
        (merge patterns {
          total-notifications-received: (+ (get total-notifications-received patterns) u1),
          last-notification: stacks-block-height
        })
      )
    (map-insert user-dismissal-patterns user
      {
        total-notifications-received: u1,
        total-dismissals: u0,
        avg-dismissal-delay: u0,
        favorite-excuse-category: EXCUSE_CATEGORY_TIME,
        avg-creativity-score: u0,
        dismissal-streak: u0,
        last-notification: stacks-block-height
      }
    )
  )
)

;; Update excuse analytics
(define-private (update-excuse-analytics (excuse-text (string-ascii 200)) (creativity-score uint) (app-name (string-ascii 50)))
  (match (map-get? excuse-analytics excuse-text)
    analytics
      (let (
        (new-count (+ (get usage-count analytics) u1))
        (current-avg (get avg-creativity-score analytics))
        (new-avg (/ (+ (* current-avg (get usage-count analytics)) creativity-score) new-count))
      )
        (map-set excuse-analytics excuse-text
          (merge analytics {
            usage-count: new-count,
            avg-creativity-score: new-avg,
            last-used: stacks-block-height,
            most-common-app: app-name
          })
        )
      )
    (map-insert excuse-analytics excuse-text
      {
        usage-count: u1,
        avg-creativity-score: creativity-score,
        first-used: stacks-block-height,
        last-used: stacks-block-height,
        most-common-app: app-name
      }
    )
  )
)

;; Update user dismissal patterns
(define-private (update-user-dismissal-patterns (user principal) (dismissal-delay uint) (excuse-category (string-ascii 50)) (creativity-score uint))
  (match (map-get? user-dismissal-patterns user)
    patterns
      (let (
        (new-dismissal-count (+ (get total-dismissals patterns) u1))
        (current-avg-delay (get avg-dismissal-delay patterns))
        (new-avg-delay (/ (+ (* current-avg-delay (get total-dismissals patterns)) dismissal-delay) new-dismissal-count))
        (current-avg-creativity (get avg-creativity-score patterns))
        (new-avg-creativity (/ (+ (* current-avg-creativity (get total-dismissals patterns)) creativity-score) new-dismissal-count))
      )
        (map-set user-dismissal-patterns user
          (merge patterns {
            total-dismissals: new-dismissal-count,
            avg-dismissal-delay: new-avg-delay,
            favorite-excuse-category: excuse-category,
            avg-creativity-score: new-avg-creativity,
            dismissal-streak: (+ (get dismissal-streak patterns) u1)
          })
        )
      )
    true
  )
)

;; Update app dismissal statistics
(define-private (update-app-dismissal-stats (app-name (string-ascii 50)) (dismissal-delay uint))
  (match (map-get? fitness-apps app-name)
    app-data
      (let (
        (new-dismissal-count (+ (get total-dismissals app-data) u1))
        (current-avg-time (get avg-dismissal-time app-data))
        (new-avg-time (if (> (get total-dismissals app-data) u0)
          (/ (+ (* current-avg-time (get total-dismissals app-data)) dismissal-delay) new-dismissal-count)
          dismissal-delay
        ))
      )
        (map-set fitness-apps app-name
          (merge app-data {
            total-dismissals: new-dismissal-count,
            avg-dismissal-time: new-avg-time
          })
        )
      )
    false
  )
)

;; Update daily dismissal statistics
(define-private (update-daily-dismissal-stats (excuse-category (string-ascii 50)))
  (let (
    (current-day (/ stacks-block-height u144)) ;; Approximate daily blocks
  )
    (match (map-get? daily-dismissal-counts current-day)
      daily-stats
        (map-set daily-dismissal-counts current-day
          (merge daily-stats {
            total-dismissals: (+ (get total-dismissals daily-stats) u1),
            top-excuse-category: excuse-category
          })
        )
      (map-insert daily-dismissal-counts current-day
        {
          total-notifications: u0,
          total-dismissals: u1,
          top-excuse-category: excuse-category,
          peak-dismissal-hour: u0
        }
      )
    )
  )
)

