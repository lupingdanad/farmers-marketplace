;; Farmers Marketplace Smart Contract
;; A decentralized platform for farmers to sell produce directly to consumers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-stock (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-not-verified (err u108))
(define-constant err-invalid-rating (err u109))
(define-constant err-transfer-failed (err u110))

;; Order status constants
(define-constant status-pending u1)
(define-constant status-delivered u2)
(define-constant status-cancelled u3)
(define-constant status-disputed u4)

;; Data Variables
(define-data-var product-id-nonce uint u0)
(define-data-var order-id-nonce uint u0)
(define-data-var platform-fee-percentage uint u2)

;; Data Maps
(define-map farmers
  principal
  {
    verified: bool,
    total-products: uint,
    total-orders: uint,
    total-rating: uint,
    rating-count: uint,
    earnings: uint,
    withdrawn: uint,
    registered-at: uint
  }
)

(define-map products
  uint
  {
    farmer: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    price-per-unit: uint,
    available-quantity: uint,
    total-sold: uint,
    total-rating: uint,
    rating-count: uint,
    active: bool,
    created-at: uint
  }
)

(define-map orders
  uint
  {
    product-id: uint,
    buyer: principal,
    farmer: principal,
    quantity: uint,
    total-price: uint,
    status: uint,
    created-at: uint,
    delivered-at: (optional uint),
    rating: (optional uint)
  }
)

(define-map farmer-balances
  principal
  uint
)

(define-map product-by-index
  uint
  uint
)

(define-map buyer-order-count
  principal
  uint
)

;; Private Functions
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (update-farmer-rating (farmer principal) (rating uint))
  (let
    (
      (farmer-data (unwrap! (map-get? farmers farmer) false))
      (new-total-rating (+ (get total-rating farmer-data) rating))
      (new-rating-count (+ (get rating-count farmer-data) u1))
    )
    (map-set farmers farmer
      (merge farmer-data {
        total-rating: new-total-rating,
        rating-count: new-rating-count
      })
    )
    true
  )
)

(define-private (update-product-rating (product-id uint) (rating uint))
  (let
    (
      (product-data (unwrap! (map-get? products product-id) false))
      (new-total-rating (+ (get total-rating product-data) rating))
      (new-rating-count (+ (get rating-count product-data) u1))
    )
    (map-set products product-id
      (merge product-data {
        total-rating: new-total-rating,
        rating-count: new-rating-count
      })
    )
    true
  )
)

;; Public Functions

;; Farmer Registration
(define-public (register-farmer)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? farmers caller)) err-already-exists)
    (map-set farmers caller {
      verified: false,
      total-products: u0,
      total-orders: u0,
      total-rating: u0,
      rating-count: u0,
      earnings: u0,
      withdrawn: u0,
      registered-at: stacks-block-height
    })
    (ok true)
  )
)

;; Admin verifies farmer
(define-public (verify-farmer (farmer principal))
  (let
    (
      (farmer-data (unwrap! (map-get? farmers farmer) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set farmers farmer
      (merge farmer-data { verified: true })
    )
    (ok true)
  )
)

;; Add new product
(define-public (add-product
    (name (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (price-per-unit uint)
    (quantity uint)
  )
  (let
    (
      (caller tx-sender)
      (farmer-data (unwrap! (map-get? farmers caller) err-not-found))
      (new-product-id (+ (var-get product-id-nonce) u1))
    )
    (asserts! (get verified farmer-data) err-not-verified)
    (asserts! (> price-per-unit u0) err-invalid-amount)
    (asserts! (> quantity u0) err-invalid-amount)
    
    (map-set products new-product-id {
      farmer: caller,
      name: name,
      description: description,
      category: category,
      price-per-unit: price-per-unit,
      available-quantity: quantity,
      total-sold: u0,
      total-rating: u0,
      rating-count: u0,
      active: true,
      created-at: stacks-block-height
    })
    
    (map-set product-by-index new-product-id new-product-id)
    
    (map-set farmers caller
      (merge farmer-data {
        total-products: (+ (get total-products farmer-data) u1)
      })
    )
    
    (var-set product-id-nonce new-product-id)
    (ok new-product-id)
  )
)

;; Update product details
(define-public (update-product-price (product-id uint) (new-price uint))
  (let
    (
      (product-data (unwrap! (map-get? products product-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get farmer product-data)) err-unauthorized)
    (asserts! (> new-price u0) err-invalid-amount)
    
    (map-set products product-id
      (merge product-data { price-per-unit: new-price })
    )
    (ok true)
  )
)

;; Update product quantity
(define-public (update-product-quantity (product-id uint) (additional-quantity uint))
  (let
    (
      (product-data (unwrap! (map-get? products product-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get farmer product-data)) err-unauthorized)
    
    (map-set products product-id
      (merge product-data {
        available-quantity: (+ (get available-quantity product-data) additional-quantity)
      })
    )
    (ok true)
  )
)

;; Deactivate product
(define-public (deactivate-product (product-id uint))
  (let
    (
      (product-data (unwrap! (map-get? products product-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get farmer product-data)) err-unauthorized)
    
    (map-set products product-id
      (merge product-data { active: false })
    )
    (ok true)
  )
)

;; Place order
(define-public (place-order (product-id uint) (quantity uint))
  (let
    (
      (caller tx-sender)
      (product-data (unwrap! (map-get? products product-id) err-not-found))
      (farmer (get farmer product-data))
      (farmer-data (unwrap! (map-get? farmers farmer) err-not-found))
      (price-per-unit (get price-per-unit product-data))
      (available-qty (get available-quantity product-data))
      (total-price (* price-per-unit quantity))
      (new-order-id (+ (var-get order-id-nonce) u1))
    )
    (asserts! (get active product-data) err-invalid-status)
    (asserts! (> quantity u0) err-invalid-amount)
    (asserts! (>= available-qty quantity) err-insufficient-stock)
    (asserts! (not (is-eq caller farmer)) err-unauthorized)
    
    ;; Transfer payment from buyer to contract
    (unwrap! (stx-transfer? total-price caller (as-contract tx-sender)) err-transfer-failed)
    
    ;; Create order
    (map-set orders new-order-id {
      product-id: product-id,
      buyer: caller,
      farmer: farmer,
      quantity: quantity,
      total-price: total-price,
      status: status-pending,
      created-at: stacks-block-height,
      delivered-at: none,
      rating: none
    })
    
    ;; Update product quantity
    (map-set products product-id
      (merge product-data {
        available-quantity: (- available-qty quantity),
        total-sold: (+ (get total-sold product-data) quantity)
      })
    )
    
    ;; Update farmer orders count
    (map-set farmers farmer
      (merge farmer-data {
        total-orders: (+ (get total-orders farmer-data) u1)
      })
    )
    
    ;; Update buyer order count
    (map-set buyer-order-count caller
      (+ (default-to u0 (map-get? buyer-order-count caller)) u1)
    )
    
    (var-set order-id-nonce new-order-id)
    (ok new-order-id)
  )
)

;; Mark order as delivered by farmer
(define-public (mark-delivered (order-id uint))
  (let
    (
      (order-data (unwrap! (map-get? orders order-id) err-not-found))
      (farmer (get farmer order-data))
    )
    (asserts! (is-eq tx-sender farmer) err-unauthorized)
    (asserts! (is-eq (get status order-data) status-pending) err-invalid-status)
    
    (map-set orders order-id
      (merge order-data {
        status: status-delivered,
        delivered-at: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

;; Confirm delivery and release payment
(define-public (confirm-delivery (order-id uint) (rating-value uint))
  (let
    (
      (order-data (unwrap! (map-get? orders order-id) err-not-found))
      (buyer (get buyer order-data))
      (farmer (get farmer order-data))
      (total-price (get total-price order-data))
      (product-id (get product-id order-data))
      (platform-fee (calculate-platform-fee total-price))
      (farmer-payment (- total-price platform-fee))
      (current-balance (default-to u0 (map-get? farmer-balances farmer)))
    )
    (asserts! (is-eq tx-sender buyer) err-unauthorized)
    (asserts! (is-eq (get status order-data) status-delivered) err-invalid-status)
    (asserts! (and (>= rating-value u1) (<= rating-value u5)) err-invalid-rating)
    
    ;; Update order with rating
    (map-set orders order-id
      (merge order-data {
        rating: (some rating-value)
      })
    )
    
    ;; Credit farmer balance
    (map-set farmer-balances farmer (+ current-balance farmer-payment))
    
    ;; Update farmer earnings
    (let
      (
        (farmer-data (unwrap! (map-get? farmers farmer) err-not-found))
      )
      (map-set farmers farmer
        (merge farmer-data {
          earnings: (+ (get earnings farmer-data) farmer-payment)
        })
      )
    )
    
    ;; Update ratings
    (update-farmer-rating farmer rating-value)
    (update-product-rating product-id rating-value)
    
    (ok true)
  )
)

;; Cancel order (only if pending)
(define-public (cancel-order (order-id uint))
  (let
    (
      (order-data (unwrap! (map-get? orders order-id) err-not-found))
      (buyer (get buyer order-data))
      (product-id (get product-id order-data))
      (quantity (get quantity order-data))
      (total-price (get total-price order-data))
      (product-data (unwrap! (map-get? products product-id) err-not-found))
    )
    (asserts! (is-eq tx-sender buyer) err-unauthorized)
    (asserts! (is-eq (get status order-data) status-pending) err-invalid-status)
    
    ;; Refund buyer
    (unwrap! (as-contract (stx-transfer? total-price tx-sender buyer)) err-transfer-failed)
    
    ;; Update order status
    (map-set orders order-id
      (merge order-data { status: status-cancelled })
    )
    
    ;; Restore product quantity
    (map-set products product-id
      (merge product-data {
        available-quantity: (+ (get available-quantity product-data) quantity)
      })
    )
    
    (ok true)
  )
)

;; Farmer withdraws earnings
(define-public (withdraw-earnings (amount uint))
  (let
    (
      (caller tx-sender)
      (current-balance (default-to u0 (map-get? farmer-balances caller)))
      (farmer-data (unwrap! (map-get? farmers caller) err-not-found))
    )
    (asserts! (>= current-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer funds to farmer
    (unwrap! (as-contract (stx-transfer? amount tx-sender caller)) err-transfer-failed)
    
    ;; Update balance
    (map-set farmer-balances caller (- current-balance amount))
    
    ;; Update withdrawn amount
    (map-set farmers caller
      (merge farmer-data {
        withdrawn: (+ (get withdrawn farmer-data) amount)
      })
    )
    
    (ok true)
  )
)

;; Admin dispute resolution
(define-public (resolve-dispute (order-id uint) (refund-buyer bool))
  (let
    (
      (order-data (unwrap! (map-get? orders order-id) err-not-found))
      (buyer (get buyer order-data))
      (farmer (get farmer order-data))
      (total-price (get total-price order-data))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (if refund-buyer
      (begin
        ;; Refund buyer
        (unwrap! (as-contract (stx-transfer? total-price tx-sender buyer)) err-transfer-failed)
        (map-set orders order-id
          (merge order-data { status: status-disputed })
        )
        (ok true)
      )
      (begin
        ;; Pay farmer
        (let
          (
            (current-balance (default-to u0 (map-get? farmer-balances farmer)))
          )
          (map-set farmer-balances farmer (+ current-balance total-price))
          (map-set orders order-id
            (merge order-data { status: status-disputed })
          )
          (ok true)
        )
      )
    )
  )
)

;; Update platform fee
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u10) err-invalid-amount)
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-product (product-id uint))
  (map-get? products product-id)
)

(define-read-only (get-order (order-id uint))
  (map-get? orders order-id)
)

(define-read-only (get-farmer (farmer principal))
  (map-get? farmers farmer)
)

(define-read-only (get-farmer-balance (farmer principal))
  (ok (default-to u0 (map-get? farmer-balances farmer)))
)

(define-read-only (get-product-count)
  (ok (var-get product-id-nonce))
)

(define-read-only (get-order-count)
  (ok (var-get order-id-nonce))
)

(define-read-only (get-buyer-order-count (buyer principal))
  (ok (default-to u0 (map-get? buyer-order-count buyer)))
)

(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (calculate-order-total (product-id uint) (quantity uint))
  (let
    (
      (product-data (unwrap! (map-get? products product-id) err-not-found))
    )
    (ok (* (get price-per-unit product-data) quantity))
  )
)

(define-read-only (get-farmer-rating (farmer principal))
  (let
    (
      (farmer-data (unwrap! (map-get? farmers farmer) err-not-found))
      (rating-count (get rating-count farmer-data))
    )
    (if (> rating-count u0)
      (ok (/ (get total-rating farmer-data) rating-count))
      (ok u0)
    )
  )
)

(define-read-only (get-product-rating (product-id uint))
  (let
    (
      (product-data (unwrap! (map-get? products product-id) err-not-found))
      (rating-count (get rating-count product-data))
    )
    (if (> rating-count u0)
      (ok (/ (get total-rating product-data) rating-count))
      (ok u0)
    )
  )
)

;; title: farmers-marketplace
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

