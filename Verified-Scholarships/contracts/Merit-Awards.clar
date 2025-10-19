;; Merit-Based Scholarship Distribution Platform Smart Contract
;; A decentralized system for creating skill-verified scholarship programs where administrators
;; establish scholarship funds with specific skill requirements, authorized verifiers validate
;; applicant competencies, and qualified students receive merit-based financial awards through
;; a transparent and auditable blockchain process

;; Authorization and validation error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-VERIFIER-NOT-AUTHORIZED (err u112))
(define-constant ERR-INVALID-PARAMETERS (err u106))

;; Resource lookup error codes
(define-constant ERR-SCHOLARSHIP-NOT-FOUND (err u101))
(define-constant ERR-SKILL-NOT-FOUND (err u102))
(define-constant ERR-APPLICATION-NOT-FOUND (err u105))

;; State and status error codes
(define-constant ERR-SCHOLARSHIP-INACTIVE (err u107))
(define-constant ERR-DEADLINE-PASSED (err u110))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))

;; Application and verification error codes
(define-constant ERR-ALREADY-APPLIED (err u104))
(define-constant ERR-ALREADY-AWARDED (err u108))
(define-constant ERR-SKILL-NOT-VERIFIED (err u109))
(define-constant ERR-MINIMUM-REQUIREMENTS-NOT-MET (err u111))

;; Administrative principal with full system privileges
(define-constant contract-owner tx-sender)

;; Sequential identifier counters for unique record tracking
(define-data-var scholarship-id-counter uint u1)
(define-data-var skill-id-counter uint u1)

;; Core scholarship program registry with eligibility criteria and funding limits
(define-map scholarship-programs
    { program-id: uint }
    {
        program-title: (string-ascii 100),
        program-description: (string-ascii 500),
        award-amount-per-recipient: uint,
        maximum-award-recipients: uint,
        total-recipients-awarded: uint,
        application-deadline-height: uint,
        required-skill-identifiers: (list 10 uint),
        minimum-proficiency-level: uint,
        program-active-status: bool,
        program-creator-principal: principal
    }
)

;; Skill taxonomy registry defining verifiable competencies
(define-map skill-definitions
    { skill-identifier: uint }
    {
        skill-name: (string-ascii 50),
        skill-description: (string-ascii 200),
        verification-requirements: (string-ascii 300),
        skill-active-status: bool,
        skill-creator-principal: principal
    }
)

;; User competency ledger tracking verified skill achievements
(define-map verified-user-competencies
    { student-principal: principal, skill-identifier: uint }
    {
        proficiency-level: uint,
        verification-block-height: uint,
        verifying-principal: principal,
        supporting-evidence-hash: (string-ascii 64)
    }
)

;; Scholarship application registry with submission details
(define-map program-applications
    { applicant-principal: principal, program-id: uint }
    {
        submission-block-height: uint,
        application-status: (string-ascii 20),
        submitted-skill-identifiers: (list 10 uint),
        supporting-evidence-hashes: (list 10 (string-ascii 64))
    }
)

;; Award disbursement ledger tracking payment status
(define-map scholarship-disbursements
    { recipient-principal: principal, program-id: uint }
    {
        award-block-height: uint,
        disbursement-amount: uint,
        payment-completed: bool,
        payment-transaction-reference: (optional (string-ascii 64))
    }
)

;; Verifier authorization registry for quality assurance
(define-map skill-verifier-authorizations
    { verifier-principal: principal, skill-identifier: uint }
    { 
        authorization-active: bool, 
        authorization-block-height: uint 
    }
)

;; Retrieves complete scholarship program configuration
(define-read-only (get-scholarship-program-details (program-id uint))
    (map-get? scholarship-programs { program-id: program-id })
)

;; Retrieves skill definition and verification criteria
(define-read-only (get-skill-definition-details (skill-identifier uint))
    (map-get? skill-definitions { skill-identifier: skill-identifier })
)

;; Retrieves verified competency record for specific user and skill
(define-read-only (get-user-verified-skill (student-principal principal) (skill-identifier uint))
    (map-get? verified-user-competencies { student-principal: student-principal, skill-identifier: skill-identifier })
)

;; Retrieves application submission details
(define-read-only (get-application-details (applicant-principal principal) (program-id uint))
    (map-get? program-applications { applicant-principal: applicant-principal, program-id: program-id })
)

;; Retrieves award disbursement record
(define-read-only (get-disbursement-details (recipient-principal principal) (program-id uint))
    (map-get? scholarship-disbursements { recipient-principal: recipient-principal, program-id: program-id })
)

;; Checks if principal has verification authority for specific skill
(define-read-only (check-verifier-authorization (verifier-principal principal) (skill-identifier uint))
    (default-to false 
        (get authorization-active 
            (map-get? skill-verifier-authorizations 
                { verifier-principal: verifier-principal, skill-identifier: skill-identifier })))
)

;; Returns current scholarship program identifier sequence
(define-read-only (get-current-scholarship-counter)
    (var-get scholarship-id-counter)
)

;; Returns current skill identifier sequence
(define-read-only (get-current-skill-counter)
    (var-get skill-id-counter)
)

;; Evaluates whether applicant meets all scholarship eligibility requirements
(define-read-only (evaluate-applicant-eligibility (applicant-principal principal) (program-id uint))
    (match (get-scholarship-program-details program-id)
        program-configuration
        (let (
            (required-skills (get required-skill-identifiers program-configuration))
            (minimum-level (get minimum-proficiency-level program-configuration))
            (deadline (get application-deadline-height program-configuration))
            (is-active (get program-active-status program-configuration))
        )
        (and 
            is-active
            (> deadline block-height)
            (verify-applicant-has-required-skills applicant-principal required-skills minimum-level)
        ))
        false
    )
)

;; Validates that applicant possesses all required skills at minimum proficiency
(define-private (verify-applicant-has-required-skills 
    (applicant-principal principal) 
    (required-skill-list (list 10 uint)) 
    (minimum-level uint))
    (fold validate-single-skill-requirement required-skill-list true)
)

;; Validates individual skill requirement for fold operation
(define-private (validate-single-skill-requirement (skill-identifier uint) (accumulator bool))
    (and accumulator
        (match (get-user-verified-skill tx-sender skill-identifier)
            competency-record (>= (get proficiency-level competency-record) (var-get skill-id-counter))
            false
        )
    )
)

;; Validates description string length and content
(define-private (validate-description-format (description (string-ascii 500)))
    (and 
        (> (len description) u0)
        (<= (len description) u500)
    )
)

;; Validates skill identifier list structure
(define-private (validate-skill-list-format (skill-list (list 10 uint)))
    (and 
        (> (len skill-list) u0)
        (<= (len skill-list) u10)
    )
)

;; Validates verification criteria string format
(define-private (validate-verification-criteria-format (criteria (string-ascii 300)))
    (and 
        (> (len criteria) u0)
        (<= (len criteria) u300)
    )
)

;; Validates evidence hash list structure
(define-private (validate-evidence-hash-list (hash-list (list 10 (string-ascii 64))))
    (and 
        (> (len hash-list) u0)
        (<= (len hash-list) u10)
    )
)

;; Validates principal is not zero address equivalent
(define-private (validate-principal-address (target-principal principal))
    (not (is-eq target-principal 'SP000000000000000000002Q6VF78))
)

;; Checks if caller has creator privileges
(define-private (has-creator-privileges (caller-principal principal))
    (is-eq caller-principal contract-owner)
)

;; Creates new scholarship program with eligibility criteria and funding parameters
(define-public (establish-scholarship-program 
    (program-title (string-ascii 100))
    (program-description (string-ascii 500))
    (award-amount uint)
    (recipient-limit uint)
    (deadline-height uint)
    (required-skills (list 10 uint))
    (minimum-level uint)
)
    (let (
        (new-program-id (var-get scholarship-id-counter))
    )
    (if (or (is-eq tx-sender contract-owner) (has-creator-privileges tx-sender))
        (begin
            (asserts! (> (len program-title) u0) ERR-INVALID-PARAMETERS)
            (asserts! (validate-description-format program-description) ERR-INVALID-PARAMETERS)
            (asserts! (> award-amount u0) ERR-INVALID-PARAMETERS)
            (asserts! (> recipient-limit u0) ERR-INVALID-PARAMETERS)
            (asserts! (> deadline-height block-height) ERR-INVALID-PARAMETERS)
            (asserts! (> minimum-level u0) ERR-INVALID-PARAMETERS)
            (asserts! (validate-skill-list-format required-skills) ERR-INVALID-PARAMETERS)
            
            (map-set scholarship-programs
                { program-id: new-program-id }
                {
                    program-title: program-title,
                    program-description: program-description,
                    award-amount-per-recipient: award-amount,
                    maximum-award-recipients: recipient-limit,
                    total-recipients-awarded: u0,
                    application-deadline-height: deadline-height,
                    required-skill-identifiers: required-skills,
                    minimum-proficiency-level: minimum-level,
                    program-active-status: true,
                    program-creator-principal: tx-sender
                }
            )
            
            (var-set scholarship-id-counter (+ new-program-id u1))
            (ok new-program-id)
        )
        ERR-UNAUTHORIZED-ACCESS
    ))
)

;; Registers new skill definition in the competency taxonomy
(define-public (register-skill-definition 
    (skill-name (string-ascii 50))
    (skill-description (string-ascii 200))
    (verification-requirements (string-ascii 300))
)
    (let (
        (new-skill-id (var-get skill-id-counter))
    )
    (if (or (is-eq tx-sender contract-owner) (has-creator-privileges tx-sender))
        (begin
            (asserts! (> (len skill-name) u0) ERR-INVALID-PARAMETERS)
            (asserts! (> (len skill-description) u0) ERR-INVALID-PARAMETERS)
            (asserts! (validate-verification-criteria-format verification-requirements) ERR-INVALID-PARAMETERS)
            
            (map-set skill-definitions
                { skill-identifier: new-skill-id }
                {
                    skill-name: skill-name,
                    skill-description: skill-description,
                    verification-requirements: verification-requirements,
                    skill-active-status: true,
                    skill-creator-principal: tx-sender
                }
            )
            
            (var-set skill-id-counter (+ new-skill-id u1))
            (ok new-skill-id)
        )
        ERR-UNAUTHORIZED-ACCESS
    ))
)

;; Records verified competency for user after validation
(define-public (certify-user-competency 
    (student-principal principal)
    (skill-identifier uint)
    (proficiency-level uint)
    (evidence-hash (string-ascii 64))
)
    (begin
        (asserts! (validate-principal-address student-principal) ERR-INVALID-PARAMETERS)
        (asserts! (is-some (get-skill-definition-details skill-identifier)) ERR-SKILL-NOT-FOUND)
        (asserts! (check-verifier-authorization tx-sender skill-identifier) ERR-VERIFIER-NOT-AUTHORIZED)
        (asserts! (> proficiency-level u0) ERR-INVALID-PARAMETERS)
        (asserts! (> (len evidence-hash) u0) ERR-INVALID-PARAMETERS)
        
        (map-set verified-user-competencies
            { student-principal: student-principal, skill-identifier: skill-identifier }
            {
                proficiency-level: proficiency-level,
                verification-block-height: block-height,
                verifying-principal: tx-sender,
                supporting-evidence-hash: evidence-hash
            }
        )
        
        (ok true)
    )
)

;; Submits scholarship application with verified skills and supporting evidence
(define-public (submit-scholarship-application 
    (program-id uint)
    (submitted-skills (list 10 uint))
    (evidence-hashes (list 10 (string-ascii 64)))
)
    (let (
        (program-data (unwrap! (get-scholarship-program-details program-id) ERR-SCHOLARSHIP-NOT-FOUND))
        (existing-application (get-application-details tx-sender program-id))
    )
    (begin
        (asserts! (validate-skill-list-format submitted-skills) ERR-INVALID-PARAMETERS)
        (asserts! (validate-evidence-hash-list evidence-hashes) ERR-INVALID-PARAMETERS)
        (asserts! (get program-active-status program-data) ERR-SCHOLARSHIP-INACTIVE)
        (asserts! (> (get application-deadline-height program-data) block-height) ERR-DEADLINE-PASSED)
        (asserts! (is-none existing-application) ERR-ALREADY-APPLIED)
        (asserts! (evaluate-applicant-eligibility tx-sender program-id) ERR-MINIMUM-REQUIREMENTS-NOT-MET)
        
        (map-set program-applications
            { applicant-principal: tx-sender, program-id: program-id }
            {
                submission-block-height: block-height,
                application-status: "pending",
                submitted-skill-identifiers: submitted-skills,
                supporting-evidence-hashes: evidence-hashes
            }
        )
        
        (ok true)
    ))
)

;; Grants scholarship award to qualified applicant
(define-public (grant-scholarship-award (recipient-principal principal) (program-id uint))
    (let (
        (program-data (unwrap! (get-scholarship-program-details program-id) ERR-SCHOLARSHIP-NOT-FOUND))
        (application-data (unwrap! (get-application-details recipient-principal program-id) ERR-APPLICATION-NOT-FOUND))
        (existing-award (get-disbursement-details recipient-principal program-id))
    )
    (begin
        (asserts! (validate-principal-address recipient-principal) ERR-INVALID-PARAMETERS)
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (is-eq tx-sender (get program-creator-principal program-data))
        ) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (get program-active-status program-data) ERR-SCHOLARSHIP-INACTIVE)
        (asserts! (is-none existing-award) ERR-ALREADY-AWARDED)
        (asserts! (< (get total-recipients-awarded program-data) (get maximum-award-recipients program-data)) ERR-INSUFFICIENT-FUNDS)
        (asserts! (evaluate-applicant-eligibility recipient-principal program-id) ERR-MINIMUM-REQUIREMENTS-NOT-MET)
        
        (map-set program-applications
            { applicant-principal: recipient-principal, program-id: program-id }
            (merge application-data { application-status: "awarded" })
        )
        
        (map-set scholarship-disbursements
            { recipient-principal: recipient-principal, program-id: program-id }
            {
                award-block-height: block-height,
                disbursement-amount: (get award-amount-per-recipient program-data),
                payment-completed: false,
                payment-transaction-reference: none
            }
        )
        
        (map-set scholarship-programs
            { program-id: program-id }
            (merge program-data { 
                total-recipients-awarded: (+ (get total-recipients-awarded program-data) u1)
            })
        )
        
        (ok true)
    ))
)

;; Authorizes principal to verify specific skill competencies
(define-public (grant-verifier-authorization (verifier-principal principal) (skill-identifier uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-principal-address verifier-principal) ERR-INVALID-PARAMETERS)
        (asserts! (is-some (get-skill-definition-details skill-identifier)) ERR-SKILL-NOT-FOUND)
        
        (map-set skill-verifier-authorizations
            { verifier-principal: verifier-principal, skill-identifier: skill-identifier }
            { authorization-active: true, authorization-block-height: block-height }
        )
        
        (ok true)
    )
)

;; Deactivates scholarship program preventing new applications
(define-public (suspend-scholarship-program (program-id uint))
    (let (
        (program-data (unwrap! (get-scholarship-program-details program-id) ERR-SCHOLARSHIP-NOT-FOUND))
    )
    (begin
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (is-eq tx-sender (get program-creator-principal program-data))
        ) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set scholarship-programs
            { program-id: program-id }
            (merge program-data { program-active-status: false })
        )
        
        (ok true)
    ))
)

;; Records payment completion with transaction reference
(define-public (record-payment-completion 
    (recipient-principal principal) 
    (program-id uint) 
    (transaction-reference (string-ascii 64))
)
    (let (
        (award-data (unwrap! (get-disbursement-details recipient-principal program-id) ERR-APPLICATION-NOT-FOUND))
        (program-data (unwrap! (get-scholarship-program-details program-id) ERR-SCHOLARSHIP-NOT-FOUND))
    )
    (begin
        (asserts! (validate-principal-address recipient-principal) ERR-INVALID-PARAMETERS)
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (is-eq tx-sender (get program-creator-principal program-data))
        ) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set scholarship-disbursements
            { recipient-principal: recipient-principal, program-id: program-id }
            (merge award-data { 
                payment-completed: true,
                payment-transaction-reference: (some transaction-reference)
            })
        )
        
        (ok true)
    ))
)