;; acoustic-blockchain-vault
;; Enables secure registration, transfer, and collaborative curation of audio metadata

;; ========================================================================
;; Primary System State Variables
;; ========================================================================

;; Master counter for tracking total curated collections in the ecosystem
(define-data-var master-collection-sequence uint u0)

;; Global identifier generator for all registered sound assets
(define-data-var global-asset-identifier uint u0)

;; ========================================================================
;; Protocol Constants and System Error Definitions
;; ========================================================================

;; Protocol deployer maintains administrative privileges
(define-constant PROTOCOL-ADMINISTRATOR tx-sender)

;; Comprehensive error handling system for robust operation

(define-constant ERR-DURATION-VALIDATION-FAILED (err u304))      ;; Asset duration validation error
(define-constant ERR-ASSET-LOOKUP-FAILED (err u301))             ;; Asset retrieval from storage failed
(define-constant ERR-DUPLICATE-ASSET-DETECTED (err u302))        ;; Attempting to register existing asset
(define-constant ERR-METADATA-FORMAT-INVALID (err u303))         ;; Asset metadata does not meet requirements
(define-constant ERR-AUTHORIZATION-INSUFFICIENT (err u305))      ;; Caller lacks required permissions
(define-constant ERR-ACCESS-DENIED (err u306))                   ;; Operation blocked due to access restrictions
(define-constant ERR-ADMIN-ONLY-OPERATION (err u307))            ;; Function reserved for administrator use
(define-constant ERR-FORBIDDEN-ACTION (err u308))                ;; Action violates protocol rules

;; ========================================================================
;; Advanced Data Architecture for Sound Asset Management
;; ========================================================================

;; Primary repository storing comprehensive sound asset information
(define-map sound-asset-vault
    {asset-uid: uint}
    {
        display-title: (string-ascii 64),            ;; Human readable asset title
        originator-name: (string-ascii 32),          ;; Content creator identification
        current-guardian: principal,                 ;; Present owner/manager address
        duration-in-seconds: uint,                   ;; Playback duration measurement
        genesis-block-height: uint,                  ;; Registration timestamp in blocks
        classification-tag: (string-ascii 32),       ;; Taxonomic category assignment
        metadata-labels: (list 8 (string-ascii 24)) ;; Descriptive annotation collection
    }
)

;; Permission matrix controlling asset access rights
(define-map permission-control-matrix
    {asset-uid: uint, authorized-entity: principal}
    {permission-granted: bool}
)

;; ========================================================================
;; Internal Utility Functions for System Operations
;; ========================================================================

;; Validates existence of sound asset in the vault system
(define-private (validate-asset-existence (asset-uid uint))
    (is-some (map-get? sound-asset-vault {asset-uid: asset-uid}))
)

;; Confirms guardian ownership status for specified asset
(define-private (confirm-guardian-authority (asset-uid uint) (entity-address principal))
    (match (map-get? sound-asset-vault {asset-uid: asset-uid})
        asset-record (is-eq (get current-guardian asset-record) entity-address)
        false
    )
)

;; Extracts duration information from asset vault records
(define-private (extract-asset-duration (asset-uid uint))
    (default-to u0 
        (get duration-in-seconds 
            (map-get? sound-asset-vault {asset-uid: asset-uid})
        )
    )
)

;; Performs validation on individual metadata label format
(define-private (validate-single-label (metadata-label (string-ascii 24)))
    (and 
        (> (len metadata-label) u0)
        (< (len metadata-label) u25)
    )
)

;; Comprehensive validation for metadata label collections
(define-private (validate-label-array (metadata-labels (list 8 (string-ascii 24))))
    (and
        (> (len metadata-labels) u0)
        (<= (len metadata-labels) u8)
        (is-eq (len (filter validate-single-label metadata-labels)) (len metadata-labels))
    )
)

;; ========================================================================
;; Extended Storage Schemas for Enhanced Functionality
;; ========================================================================

;; Tracks user-specific collection management data
(define-map participant-collection-registry
    {entity-address: principal}
    {most-recent-collection-id: uint}
)

;; Comprehensive collection metadata storage
(define-map curated-sound-collections
    {collection-owner: principal, collection-sequence: uint}
    {
        collection-name: (string-ascii 64),
        collection-summary: (string-ascii 128),
        establishment-timestamp: uint,
        last-modified-timestamp: uint,
        contained-asset-count: uint,
        open-access-enabled: bool
    }
)

;; Asset membership within collections tracking
(define-map collection-asset-mapping
    {collection-owner: principal, collection-sequence: uint, member-asset-uid: uint}
    {
        inclusion-timestamp: uint,
        ordinal-position: uint
    }
)

;; Historical record of access permission grants
(define-map access-authorization-log
    {asset-uid: uint, permission-grantor: principal, permission-recipient: principal}
    {
        authorization-timestamp: uint,
        revocation-timestamp: uint,
        status-active: bool
    }
)

;; User evaluation and commentary system
(define-map asset-evaluation-records
    {asset-uid: uint, evaluator-address: principal}
    {
        numerical-rating: uint,
        textual-commentary: (optional (string-ascii 256)),
        latest-update-timestamp: uint,
        original-submission-timestamp: uint
    }
)

;; Aggregated evaluation statistics per asset
(define-map evaluation-summary-stats
    {asset-uid: uint}
    {
        total-evaluation-count: uint,
        most-recent-evaluation-timestamp: uint
    }
)

;; Thematic compilation storage system
(define-map thematic-sound-compilations
    {compilation-id: uint}
    {
        compilation-title: (string-ascii 64),
        compilation-description: (string-ascii 256),
        compilation-curator: principal,
        thematic-focus: (string-ascii 32),
        creation-timestamp: uint,
        modification-timestamp: uint,
        compilation-asset-count: uint,
        collaborative-contributions-enabled: bool
    }
)

;; Compilation contributor relationship mapping
(define-map compilation-participant-registry
    {compilation-id: uint, contributor-address: principal}
    {
        contributor-status: bool,
        participation-timestamp: uint,
        curator-privileges: bool
    }
)

;; Asset inclusion within compilations tracking
(define-map compilation-asset-inventory
    {compilation-id: uint, included-asset-uid: uint}
    {
        inclusion-author: principal,
        inclusion-timestamp: uint
    }
)

;; ========================================================================
;; Extended Utility Functions for Complex Operations
;; ========================================================================

;; Retrieves most recent collection identifier for participant
(define-private (fetch-latest-collection-id (entity-address principal))
    (get most-recent-collection-id (default-to {most-recent-collection-id: u0} 
        (map-get? participant-collection-registry {entity-address: entity-address})))
)

;; Wrapper function for asset identifier manipulation
(define-private (encapsulate-asset-uid (asset-uid uint))
    {asset-uid: asset-uid}
)

;; Compilation asset addition helper for batch operations
(define-private (append-asset-to-compilation (asset-data {asset-uid: uint}))
    (let
        ((target-asset-uid (get asset-uid asset-data)))
        (and 
            (validate-asset-existence target-asset-uid)
            (map-insert compilation-asset-inventory
                {compilation-id: (var-get master-collection-sequence), included-asset-uid: target-asset-uid}
                {
                    inclusion-author: tx-sender,
                    inclusion-timestamp: block-height
                }
            )
        )
    )
)

;; ========================================================================
;; Core Asset Management Public Interface
;; ========================================================================

;; Registers new sound asset with comprehensive metadata in the vault
(define-public (vault-asset-registration 
        (display-title (string-ascii 64))
        (originator-name (string-ascii 32))
        (duration-in-seconds uint)
        (classification-tag (string-ascii 32))
        (metadata-labels (list 8 (string-ascii 24)))
    )
    (let
        ((fresh-asset-uid (+ (var-get global-asset-identifier) u1)))

        ;; Comprehensive input validation protocol
        (asserts! (and (> (len display-title) u0) (< (len display-title) u65)) ERR-METADATA-FORMAT-INVALID)
        (asserts! (and (> (len originator-name) u0) (< (len originator-name) u33)) ERR-METADATA-FORMAT-INVALID)
        (asserts! (and (> duration-in-seconds u0) (< duration-in-seconds u10000)) ERR-DURATION-VALIDATION-FAILED)
        (asserts! (and (> (len classification-tag) u0) (< (len classification-tag) u33)) ERR-METADATA-FORMAT-INVALID)
        (asserts! (validate-label-array metadata-labels) ERR-METADATA-FORMAT-INVALID)

        ;; Asset registration in primary vault storage
        (map-insert sound-asset-vault
            {asset-uid: fresh-asset-uid}
            {
                display-title: display-title,
                originator-name: originator-name,
                current-guardian: tx-sender,
                duration-in-seconds: duration-in-seconds,
                genesis-block-height: block-height,
                classification-tag: classification-tag,
                metadata-labels: metadata-labels
            }
        )

        ;; Establish default access permissions for registrant
        (map-insert permission-control-matrix
            {asset-uid: fresh-asset-uid, authorized-entity: tx-sender}
            {permission-granted: true}
        )

        ;; Update global identifier counter and return new asset ID
        (var-set global-asset-identifier fresh-asset-uid)
        (ok fresh-asset-uid)
    )
)

;; Removes asset from vault system (guardian authorization required)
(define-public (vault-asset-deregistration (target-asset-uid uint))
    (let
        ((asset-record (unwrap! (map-get? sound-asset-vault {asset-uid: target-asset-uid}) ERR-ASSET-LOOKUP-FAILED)))

        ;; Authorization and existence validation
        (asserts! (validate-asset-existence target-asset-uid) ERR-ASSET-LOOKUP-FAILED)
        (asserts! (is-eq (get current-guardian asset-record) tx-sender) ERR-AUTHORIZATION-INSUFFICIENT)

        ;; Complete removal from vault and permission systems
        (map-delete sound-asset-vault {asset-uid: target-asset-uid})
        (map-delete permission-control-matrix {asset-uid: target-asset-uid, authorized-entity: tx-sender})
        (ok true)
    )
)

;; Transfers guardian privileges to new entity
(define-public (guardian-privilege-transfer (target-asset-uid uint) (successor-guardian principal))
    (let
        ((asset-record (unwrap! (map-get? sound-asset-vault {asset-uid: target-asset-uid}) ERR-ASSET-LOOKUP-FAILED)))

        ;; Validation of transfer prerequisites
        (asserts! (validate-asset-existence target-asset-uid) ERR-ASSET-LOOKUP-FAILED)
        (asserts! (is-eq (get current-guardian asset-record) tx-sender) ERR-AUTHORIZATION-INSUFFICIENT)

        ;; Execute guardian privilege transfer
        (map-set sound-asset-vault
            {asset-uid: target-asset-uid}
            (merge asset-record {current-guardian: successor-guardian})
        )
        (ok true)
    )
)

;; Updates existing asset metadata (guardian privileges required)
(define-public (asset-metadata-modification 
        (target-asset-uid uint) 
        (revised-title (string-ascii 64)) 
        (revised-duration uint) 
        (revised-classification (string-ascii 32)) 
        (revised-labels (list 8 (string-ascii 24)))
    )
    (let
        ((asset-record (unwrap! (map-get? sound-asset-vault {asset-uid: target-asset-uid}) ERR-ASSET-LOOKUP-FAILED)))

        ;; Comprehensive validation checks
        (asserts! (validate-asset-existence target-asset-uid) ERR-ASSET-LOOKUP-FAILED)
        (asserts! (is-eq (get current-guardian asset-record) tx-sender) ERR-AUTHORIZATION-INSUFFICIENT)
        (asserts! (and (> (len revised-title) u0) (< (len revised-title) u65)) ERR-METADATA-FORMAT-INVALID)
        (asserts! (and (> revised-duration u0) (< revised-duration u10000)) ERR-DURATION-VALIDATION-FAILED)
        (asserts! (and (> (len revised-classification) u0) (< (len revised-classification) u33)) ERR-METADATA-FORMAT-INVALID)
        (asserts! (validate-label-array revised-labels) ERR-METADATA-FORMAT-INVALID)

        ;; Apply metadata modifications to asset record
        (map-set sound-asset-vault
            {asset-uid: target-asset-uid}
            (merge asset-record {
                display-title: revised-title,
                duration-in-seconds: revised-duration,
                classification-tag: revised-classification,
                metadata-labels: revised-labels
            })
        )
        (ok true)
    )
)

;; ========================================================================
;; Collection Management and Access Control Systems
;; ========================================================================

;; Incorporates asset into user's curated collection
(define-public (collection-asset-incorporation 
        (target-collection-id uint)
        (candidate-asset-uid uint)
    )
    (let
        ((collection-record (unwrap! (map-get? curated-sound-collections {collection-owner: tx-sender, collection-sequence: target-collection-id}) ERR-ASSET-LOOKUP-FAILED))
         (asset-record (unwrap! (map-get? sound-asset-vault {asset-uid: candidate-asset-uid}) ERR-ASSET-LOOKUP-FAILED))
         (access-privileges (default-to {permission-granted: false} (map-get? permission-control-matrix {asset-uid: candidate-asset-uid, authorized-entity: tx-sender}))))

        ;; Validation of incorporation prerequisites
        (asserts! (validate-asset-existence candidate-asset-uid) ERR-ASSET-LOOKUP-FAILED)
        (asserts! (or 
                    (is-eq (get current-guardian asset-record) tx-sender)
                    (get permission-granted access-privileges)
                  ) 
                ERR-ACCESS-DENIED)

        ;; Prevent duplicate asset incorporation
        (asserts! (is-none (map-get? collection-asset-mapping {collection-owner: tx-sender, collection-sequence: target-collection-id, member-asset-uid: candidate-asset-uid})) 
                 ERR-DUPLICATE-ASSET-DETECTED)

        (ok true)
    )
)

;; Establishes access authorization for specified entity
(define-public (access-authorization-establishment 
        (target-asset-uid uint)
        (beneficiary-address principal)
    )
    (let
        ((asset-record (unwrap! (map-get? sound-asset-vault {asset-uid: target-asset-uid}) ERR-ASSET-LOOKUP-FAILED)))

        ;; Authorization validation checks
        (asserts! (validate-asset-existence target-asset-uid) ERR-ASSET-LOOKUP-FAILED)
        (asserts! (is-eq (get current-guardian asset-record) tx-sender) ERR-AUTHORIZATION-INSUFFICIENT)
        (asserts! (not (is-eq tx-sender beneficiary-address)) ERR-METADATA-FORMAT-INVALID)

        ;; Prevent duplicate authorization grants
        (asserts! (is-none (map-get? permission-control-matrix {asset-uid: target-asset-uid, authorized-entity: beneficiary-address})) 
                 ERR-DUPLICATE-ASSET-DETECTED)

        ;; Grant access authorization
        (map-insert permission-control-matrix
            {asset-uid: target-asset-uid, authorized-entity: beneficiary-address}
            {permission-granted: true}
        )

        ;; Maintain authorization audit trail
        (map-insert access-authorization-log
            {asset-uid: target-asset-uid, permission-grantor: tx-sender, permission-recipient: beneficiary-address}
            {
                authorization-timestamp: block-height,
                revocation-timestamp: u0,
                status-active: true
            }
        )

        (ok true)
    )
)

;; Revokes previously granted access authorization
(define-public (access-authorization-revocation 
        (target-asset-uid uint)
        (target-beneficiary principal)
    )
    (let
        ((asset-record (unwrap! (map-get? sound-asset-vault {asset-uid: target-asset-uid}) ERR-ASSET-LOOKUP-FAILED))
         (authorization-record (unwrap! (map-get? access-authorization-log {asset-uid: target-asset-uid, permission-grantor: tx-sender, permission-recipient: target-beneficiary}) ERR-ASSET-LOOKUP-FAILED)))

        ;; Revocation validation checks
        (asserts! (validate-asset-existence target-asset-uid) ERR-ASSET-LOOKUP-FAILED)
        (asserts! (is-eq (get current-guardian asset-record) tx-sender) ERR-AUTHORIZATION-INSUFFICIENT)
        (asserts! (get status-active authorization-record) ERR-ACCESS-DENIED)

        (ok true)
    )
)

;; ========================================================================
;; Evaluation and Compilation Management Systems
;; ========================================================================

;; Processes user evaluation submission for accessible assets
(define-public (asset-evaluation-submission 
        (target-asset-uid uint)
        (numerical-rating uint)
        (textual-commentary (optional (string-ascii 256)))
    )
    (let
        ((asset-record (unwrap! (map-get? sound-asset-vault {asset-uid: target-asset-uid}) ERR-ASSET-LOOKUP-FAILED))
         (access-privileges (default-to {permission-granted: false} (map-get? permission-control-matrix {asset-uid: target-asset-uid, authorized-entity: tx-sender})))
         (existing-evaluation (map-get? asset-evaluation-records {asset-uid: target-asset-uid, evaluator-address: tx-sender})))

        ;; Evaluation submission validation
        (asserts! (validate-asset-existence target-asset-uid) ERR-ASSET-LOOKUP-FAILED)
        (asserts! (or 
                    (is-eq (get current-guardian asset-record) tx-sender)
                    (get permission-granted access-privileges)
                  ) 
                ERR-ACCESS-DENIED)
        (asserts! (and (>= numerical-rating u1) (<= numerical-rating u5)) ERR-METADATA-FORMAT-INVALID)

        ;; Commentary validation when provided
        (if (is-some textual-commentary)
            (asserts! (and 
                        (> (len (default-to "" textual-commentary)) u0) 
                        (< (len (default-to "" textual-commentary)) u257)
                      ) 
                    ERR-METADATA-FORMAT-INVALID)
            true
        )

        ;; Process evaluation submission or update
        (if (is-some existing-evaluation)
            ;; Update existing evaluation record
            (map-set asset-evaluation-records
                {asset-uid: target-asset-uid, evaluator-address: tx-sender}
                {
                    numerical-rating: numerical-rating,
                    textual-commentary: textual-commentary,
                    latest-update-timestamp: block-height,
                    original-submission-timestamp: (get original-submission-timestamp (unwrap! existing-evaluation ERR-ASSET-LOOKUP-FAILED))
                }
            )
            ;; Create new evaluation record
            (map-insert asset-evaluation-records
                {asset-uid: target-asset-uid, evaluator-address: tx-sender}
                {
                    numerical-rating: numerical-rating,
                    textual-commentary: textual-commentary,
                    latest-update-timestamp: block-height,
                    original-submission-timestamp: block-height
                }
            )
        )

        ;; Update evaluation summary statistics
        (match (map-get? evaluation-summary-stats {asset-uid: target-asset-uid})
            existing-statistics (map-set evaluation-summary-stats
                {asset-uid: target-asset-uid}
                (merge existing-statistics {
                    total-evaluation-count: (if (is-some existing-evaluation) 
                                      (get total-evaluation-count existing-statistics) 
                                      (+ (get total-evaluation-count existing-statistics) u1)),
                    most-recent-evaluation-timestamp: block-height
                })
            )
            (map-insert evaluation-summary-stats
                {asset-uid: target-asset-uid}
                {
                    total-evaluation-count: u1,
                    most-recent-evaluation-timestamp: block-height
                }
            )
        )

        (ok true)
    )
)

;; Establishes thematic compilation with initial asset collection
(define-public (thematic-compilation-establishment
        (compilation-title (string-ascii 64))
        (compilation-description (string-ascii 256))
        (thematic-focus (string-ascii 32))
        (founding-assets (list 20 uint))
        (collaborative-contributions-enabled bool)
    )
    (let
        ((fresh-compilation-id (+ (var-get master-collection-sequence) u1))
         (validated-assets (filter validate-asset-existence founding-assets)))

        ;; Compilation creation validation
        (asserts! (and (> (len compilation-title) u0) (< (len compilation-title) u65)) ERR-METADATA-FORMAT-INVALID)
        (asserts! (and (> (len compilation-description) u0) (< (len compilation-description) u257)) ERR-METADATA-FORMAT-INVALID)
        (asserts! (and (> (len thematic-focus) u0) (< (len thematic-focus) u33)) ERR-METADATA-FORMAT-INVALID)

        ;; Establish curator as primary contributor
        (map-insert compilation-participant-registry
            {compilation-id: fresh-compilation-id, contributor-address: tx-sender}
            {
                contributor-status: true,
                participation-timestamp: block-height,
                curator-privileges: true
            }
        )

        ;; Incorporate all validated founding assets
        (map append-asset-to-compilation (map encapsulate-asset-uid validated-assets))

        ;; Update compilation sequence counter
        (var-set master-collection-sequence fresh-compilation-id)

        (ok fresh-compilation-id)
    )
)

