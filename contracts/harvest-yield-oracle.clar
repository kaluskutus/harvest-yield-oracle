;; Harvest Yield Prediction Oracle
;; A decentralized oracle system for agricultural yield predictions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-oracle-not-found (err u102))
(define-constant err-prediction-not-found (err u103))
(define-constant err-invalid-confidence (err u104))
(define-constant err-invalid-yield (err u105))
(define-constant err-already-registered (err u106))
(define-constant err-region-not-found (err u107))
(define-constant err-crop-not-found (err u108))
(define-constant err-already-validated (err u109))
(define-constant err-invalid-accuracy (err u110))
(define-constant err-insufficient-reputation (err u111))
(define-constant err-invalid-parameters (err u112))

;; Data Variables
(define-data-var next-oracle-id uint u1)
(define-data-var next-prediction-id uint u1)
(define-data-var next-region-id uint u1)
(define-data-var next-crop-id uint u1)
(define-data-var min-reputation-score uint u50)
(define-data-var prediction-fee uint u1000000)

;; Data Maps

;; Oracle registry with reputation tracking
(define-map oracles
  { oracle-id: uint }
  {
    address: principal,
    name: (string-ascii 50),
    reputation-score: uint,
    total-predictions: uint,
    accurate-predictions: uint,
    active: bool,
    registered-at: uint
  }
)

;; Address to oracle ID mapping
(define-map oracle-addresses
  { address: principal }
  { oracle-id: uint }
)

;; Yield predictions
(define-map predictions
  { prediction-id: uint }
  {
    oracle-id: uint,
    crop-id: uint,
    region-id: uint,
    predicted-yield: uint,
    confidence-score: uint,
    rainfall-mm: uint,
    temperature-avg: uint,
    soil-quality-score: uint,
    predicted-harvest-block: uint,
    submitted-at: uint,
    validated: bool
  }
)

;; Actual harvest yields for validation
(define-map actual-yields
  { crop-id: uint, region-id: uint, harvest-block: uint }
  {
    actual-yield: uint,
    recorded-by: principal,
    recorded-at: uint,
    verified: bool
  }
)

;; Region definitions
(define-map regions
  { region-id: uint }
  {
    name: (string-ascii 50),
    latitude: int,
    longitude: int,
    area-hectares: uint,
    active: bool
  }
)

;; Crop type definitions
(define-map crops
  { crop-id: uint }
  {
    name: (string-ascii 30),
    typical-yield-range-min: uint,
    typical-yield-range-max: uint,
    growing-season-blocks: uint,
    active: bool
  }
)

;; Prediction accuracy records
(define-map prediction-validations
  { prediction-id: uint }
  {
    actual-yield: uint,
    accuracy-percentage: uint,
    validated-at: uint,
    reward-distributed: bool
  }
)

;; Oracle performance by crop type
(define-map oracle-crop-stats
  { oracle-id: uint, crop-id: uint }
  {
    total-predictions: uint,
    accurate-predictions: uint,
    avg-accuracy: uint
  }
)

;; Read-only functions

;; Get oracle information
(define-read-only (get-oracle (oracle-id uint))
  (map-get? oracles { oracle-id: oracle-id })
)

;; Get oracle by address
(define-read-only (get-oracle-by-address (address principal))
  (match (map-get? oracle-addresses { address: address })
    oracle-data (map-get? oracles { oracle-id: (get oracle-id oracle-data) })
    none
  )
)

;; Get prediction details
(define-read-only (get-prediction (prediction-id uint))
  (map-get? predictions { prediction-id: prediction-id })
)

;; Get actual yield data
(define-read-only (get-actual-yield (crop-id uint) (region-id uint) (harvest-block uint))
  (map-get? actual-yields { crop-id: crop-id, region-id: region-id, harvest-block: harvest-block })
)

;; Get region information
(define-read-only (get-region (region-id uint))
  (map-get? regions { region-id: region-id })
)

;; Get crop information
(define-read-only (get-crop (crop-id uint))
  (map-get? crops { crop-id: crop-id })
)

;; Get prediction validation result
(define-read-only (get-prediction-validation (prediction-id uint))
  (map-get? prediction-validations { prediction-id: prediction-id })
)

;; Get oracle crop-specific statistics
(define-read-only (get-oracle-crop-stats (oracle-id uint) (crop-id uint))
  (map-get? oracle-crop-stats { oracle-id: oracle-id, crop-id: crop-id })
)

;; Calculate accuracy percentage between predicted and actual yield
(define-read-only (calculate-accuracy (predicted uint) (actual uint))
  (let
    (
      (difference (if (> predicted actual)
                     (- predicted actual)
                     (- actual predicted)))
      (percentage-diff (/ (* difference u100) actual))
      (accuracy (if (>= percentage-diff u100)
                   u0
                   (- u100 percentage-diff)))
    )
    (ok accuracy)
  )
)

;; Check if address is registered oracle
(define-read-only (is-oracle (address principal))
  (is-some (map-get? oracle-addresses { address: address }))
)

;; Get current prediction fee
(define-read-only (get-prediction-fee)
  (ok (var-get prediction-fee))
)

;; Get minimum reputation score required
(define-read-only (get-min-reputation)
  (ok (var-get min-reputation-score))
)

;; Public functions

;; Register a new oracle
(define-public (register-oracle (name (string-ascii 50)))
  (let
    (
      (oracle-id (var-get next-oracle-id))
      (caller tx-sender)
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? oracle-addresses { address: caller })) err-already-registered)
    
    (map-set oracles
      { oracle-id: oracle-id }
      {
        address: caller,
        name: name,
        reputation-score: u100,
        total-predictions: u0,
        accurate-predictions: u0,
        active: true,
        registered-at: stacks-block-height
      }
    )
    
    (map-set oracle-addresses
      { address: caller }
      { oracle-id: oracle-id }
    )
    
    (var-set next-oracle-id (+ oracle-id u1))
    (ok oracle-id)
  )
)

;; Add a new region
(define-public (add-region (name (string-ascii 50)) (latitude int) (longitude int) (area-hectares uint))
  (let
    (
      (region-id (var-get next-region-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> area-hectares u0) err-invalid-parameters)
    
    (map-set regions
      { region-id: region-id }
      {
        name: name,
        latitude: latitude,
        longitude: longitude,
        area-hectares: area-hectares,
        active: true
      }
    )
    
    (var-set next-region-id (+ region-id u1))
    (ok region-id)
  )
)

;; Add a new crop type
(define-public (add-crop (name (string-ascii 30)) (min-yield uint) (max-yield uint) (growing-blocks uint))
  (let
    (
      (crop-id (var-get next-crop-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< min-yield max-yield) err-invalid-parameters)
    (asserts! (> growing-blocks u0) err-invalid-parameters)
    
    (map-set crops
      { crop-id: crop-id }
      {
        name: name,
        typical-yield-range-min: min-yield,
        typical-yield-range-max: max-yield,
        growing-season-blocks: growing-blocks,
        active: true
      }
    )
    
    (var-set next-crop-id (+ crop-id u1))
    (ok crop-id)
  )
)

;; Submit a yield prediction
(define-public (submit-prediction 
  (crop-id uint)
  (region-id uint)
  (predicted-yield uint)
  (confidence-score uint)
  (rainfall-mm uint)
  (temperature-avg uint)
  (soil-quality-score uint)
  (predicted-harvest-block uint))
  (let
    (
      (prediction-id (var-get next-prediction-id))
      (caller tx-sender)
      (oracle-data (unwrap! (get-oracle-by-address caller) err-not-authorized))
      (oracle-id (unwrap! (get oracle-id (map-get? oracle-addresses { address: caller })) err-not-authorized))
    )
    ;; Validate inputs
    (asserts! (get active oracle-data) err-not-authorized)
    (asserts! (<= confidence-score u100) err-invalid-confidence)
    (asserts! (> predicted-yield u0) err-invalid-yield)
    (asserts! (is-some (map-get? regions { region-id: region-id })) err-region-not-found)
    (asserts! (is-some (map-get? crops { crop-id: crop-id })) err-crop-not-found)
    (asserts! (> predicted-harvest-block stacks-block-height) err-invalid-parameters)
    (asserts! (<= soil-quality-score u100) err-invalid-parameters)
    
    ;; Store prediction
    (map-set predictions
      { prediction-id: prediction-id }
      {
        oracle-id: oracle-id,
        crop-id: crop-id,
        region-id: region-id,
        predicted-yield: predicted-yield,
        confidence-score: confidence-score,
        rainfall-mm: rainfall-mm,
        temperature-avg: temperature-avg,
        soil-quality-score: soil-quality-score,
        predicted-harvest-block: predicted-harvest-block,
        submitted-at: stacks-block-height,
        validated: false
      }
    )
    
    ;; Update oracle statistics
    (map-set oracles
      { oracle-id: oracle-id }
      (merge oracle-data { total-predictions: (+ (get total-predictions oracle-data) u1) })
    )
    
    (var-set next-prediction-id (+ prediction-id u1))
    (ok prediction-id)
  )
)

;; Record actual harvest yield
(define-public (record-actual-yield (crop-id uint) (region-id uint) (harvest-block uint) (actual-yield uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> actual-yield u0) err-invalid-yield)
    (asserts! (is-some (map-get? regions { region-id: region-id })) err-region-not-found)
    (asserts! (is-some (map-get? crops { crop-id: crop-id })) err-crop-not-found)
    (asserts! (is-none (map-get? actual-yields { crop-id: crop-id, region-id: region-id, harvest-block: harvest-block })) err-already-validated)
    
    (map-set actual-yields
      { crop-id: crop-id, region-id: region-id, harvest-block: harvest-block }
      {
        actual-yield: actual-yield,
        recorded-by: tx-sender,
        recorded-at: stacks-block-height,
        verified: true
      }
    )
    
    (ok true)
  )
)

;; Validate a prediction against actual yield
(define-public (validate-prediction (prediction-id uint))
  (let
    (
      (prediction (unwrap! (map-get? predictions { prediction-id: prediction-id }) err-prediction-not-found))
      (oracle-id (get oracle-id prediction))
      (crop-id (get crop-id prediction))
      (region-id (get region-id prediction))
      (harvest-block (get predicted-harvest-block prediction))
      (predicted-yield (get predicted-yield prediction))
      (actual-data (unwrap! (map-get? actual-yields { crop-id: crop-id, region-id: region-id, harvest-block: harvest-block }) err-prediction-not-found))
      (actual-yield (get actual-yield actual-data))
      (accuracy (unwrap! (calculate-accuracy predicted-yield actual-yield) err-invalid-accuracy))
      (oracle-data (unwrap! (get-oracle oracle-id) err-oracle-not-found))
      (is-accurate (>= accuracy u80))
    )
    (asserts! (not (get validated prediction)) err-already-validated)
    (asserts! (get verified actual-data) err-prediction-not-found)
    
    ;; Record validation
    (map-set prediction-validations
      { prediction-id: prediction-id }
      {
        actual-yield: actual-yield,
        accuracy-percentage: accuracy,
        validated-at: stacks-block-height,
        reward-distributed: false
      }
    )
    
    ;; Mark prediction as validated
    (map-set predictions
      { prediction-id: prediction-id }
      (merge prediction { validated: true })
    )
    
    ;; Update oracle reputation
    (let
      (
        (new-accurate-count (if is-accurate (+ (get accurate-predictions oracle-data) u1) (get accurate-predictions oracle-data)))
        (new-reputation (/ (* new-accurate-count u100) (get total-predictions oracle-data)))
      )
      (map-set oracles
        { oracle-id: oracle-id }
        (merge oracle-data 
          { 
            accurate-predictions: new-accurate-count,
            reputation-score: new-reputation
          }
        )
      )
    )
    
    ;; Update crop-specific stats
    (match (map-get? oracle-crop-stats { oracle-id: oracle-id, crop-id: crop-id })
      stats
        (let
          (
            (new-total (+ (get total-predictions stats) u1))
            (new-accurate (if is-accurate (+ (get accurate-predictions stats) u1) (get accurate-predictions stats)))
            (new-avg (/ (* new-accurate u100) new-total))
          )
          (map-set oracle-crop-stats
            { oracle-id: oracle-id, crop-id: crop-id }
            {
              total-predictions: new-total,
              accurate-predictions: new-accurate,
              avg-accuracy: new-avg
            }
          )
        )
      (map-set oracle-crop-stats
        { oracle-id: oracle-id, crop-id: crop-id }
        {
          total-predictions: u1,
          accurate-predictions: (if is-accurate u1 u0),
          avg-accuracy: accuracy
        }
      )
    )
    
    (ok accuracy)
  )
)

;; Toggle oracle active status
(define-public (toggle-oracle-status (oracle-id uint))
  (let
    (
      (oracle-data (unwrap! (get-oracle oracle-id) err-oracle-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set oracles
      { oracle-id: oracle-id }
      (merge oracle-data { active: (not (get active oracle-data)) })
    )
    
    (ok (not (get active oracle-data)))
  )
)

;; Update prediction fee
(define-public (set-prediction-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set prediction-fee new-fee)
    (ok true)
  )
)

;; Update minimum reputation score
(define-public (set-min-reputation (new-min uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-min u100) err-invalid-parameters)
    (var-set min-reputation-score new-min)
    (ok true)
  )
)

;; Toggle region active status
(define-public (toggle-region-status (region-id uint))
  (let
    (
      (region-data (unwrap! (get-region region-id) err-region-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set regions
      { region-id: region-id }
      (merge region-data { active: (not (get active region-data)) })
    )
    
    (ok (not (get active region-data)))
  )
)

;; Toggle crop active status
(define-public (toggle-crop-status (crop-id uint))
  (let
    (
      (crop-data (unwrap! (get-crop crop-id) err-crop-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set crops
      { crop-id: crop-id }
      (merge crop-data { active: (not (get active crop-data)) })
    )
    
    (ok (not (get active crop-data)))
  )
)

;; title: harvest-yield-oracle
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

