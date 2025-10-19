# Merit-Based Scholarship Distribution Platform

## Overview

A decentralized smart contract system built on the Stacks blockchain for managing merit-based scholarship programs. The platform enables transparent, skill-verified scholarship distribution where administrators create scholarship funds with specific competency requirements, authorized verifiers validate applicant skills, and qualified students receive merit-based financial awards through an auditable blockchain process.

## Core Features

### Scholarship Program Management
- Create scholarship programs with customizable eligibility criteria
- Define award amounts and recipient limits
- Set application deadlines and skill requirements
- Track award distribution and remaining funds
- Suspend programs when needed

### Skill Verification System
- Register verifiable skills with detailed requirements
- Authorize trusted verifiers for specific skills
- Record and track user competencies with proficiency levels
- Maintain verification audit trail with evidence hashes

### Application Processing
- Submit applications with verified skills and supporting evidence
- Automatic eligibility verification against program requirements
- Prevent duplicate applications
- Status tracking throughout the award process

### Award Distribution
- Grant awards to qualified applicants
- Track disbursement status and payment completion
- Record transaction references for accountability
- Enforce recipient limits per program

## Architecture

### Data Structures

**scholarship-programs**
- Program metadata (title, description)
- Financial parameters (award amount, recipient limits)
- Eligibility criteria (required skills, minimum proficiency)
- Status tracking (active status, recipients awarded)
- Temporal constraints (application deadline)

**skill-definitions**
- Skill taxonomy with names and descriptions
- Verification requirements and criteria
- Active status tracking

**verified-user-competencies**
- User skill certifications with proficiency levels
- Verification metadata (block height, verifier, evidence)

**program-applications**
- Application submissions with skill claims
- Supporting evidence references
- Application status tracking

**scholarship-disbursements**
- Award records with amounts and timestamps
- Payment completion status
- Transaction references

**skill-verifier-authorizations**
- Verifier permissions for specific skills
- Authorization timestamps

## Functions

### Read-Only Functions

**get-scholarship-program-details**
```clarity
(get-scholarship-program-details (program-id uint))
```
Retrieves complete scholarship program configuration.

**get-skill-definition-details**
```clarity
(get-skill-definition-details (skill-identifier uint))
```
Retrieves skill definition and verification criteria.

**get-user-verified-skill**
```clarity
(get-user-verified-skill (student-principal principal) (skill-identifier uint))
```
Retrieves verified competency record for a specific user and skill.

**get-application-details**
```clarity
(get-application-details (applicant-principal principal) (program-id uint))
```
Retrieves application submission details.

**get-disbursement-details**
```clarity
(get-disbursement-details (recipient-principal principal) (program-id uint))
```
Retrieves award disbursement record.

**check-verifier-authorization**
```clarity
(check-verifier-authorization (verifier-principal principal) (skill-identifier uint))
```
Checks if a principal has verification authority for a specific skill.

**evaluate-applicant-eligibility**
```clarity
(evaluate-applicant-eligibility (applicant-principal principal) (program-id uint))
```
Evaluates whether an applicant meets all scholarship eligibility requirements.

### Public Functions

**establish-scholarship-program**
```clarity
(establish-scholarship-program 
    (program-title (string-ascii 100))
    (program-description (string-ascii 500))
    (award-amount uint)
    (recipient-limit uint)
    (deadline-height uint)
    (required-skills (list 10 uint))
    (minimum-level uint))
```
Creates a new scholarship program. Requires contract owner or creator privileges.

**register-skill-definition**
```clarity
(register-skill-definition 
    (skill-name (string-ascii 50))
    (skill-description (string-ascii 200))
    (verification-requirements (string-ascii 300)))
```
Registers a new skill in the competency taxonomy. Requires contract owner or creator privileges.

**certify-user-competency**
```clarity
(certify-user-competency 
    (student-principal principal)
    (skill-identifier uint)
    (proficiency-level uint)
    (evidence-hash (string-ascii 64)))
```
Records verified competency for a user. Requires authorized verifier status.

**submit-scholarship-application**
```clarity
(submit-scholarship-application 
    (program-id uint)
    (submitted-skills (list 10 uint))
    (evidence-hashes (list 10 (string-ascii 64))))
```
Submits a scholarship application with verified skills and supporting evidence.

**grant-scholarship-award**
```clarity
(grant-scholarship-award (recipient-principal principal) (program-id uint))
```
Grants scholarship award to a qualified applicant. Requires contract owner or program creator authorization.

**grant-verifier-authorization**
```clarity
(grant-verifier-authorization (verifier-principal principal) (skill-identifier uint))
```
Authorizes a principal to verify specific skill competencies. Requires contract owner status.

**suspend-scholarship-program**
```clarity
(suspend-scholarship-program (program-id uint))
```
Deactivates a scholarship program, preventing new applications. Requires contract owner or program creator authorization.

**record-payment-completion**
```clarity
(record-payment-completion 
    (recipient-principal principal) 
    (program-id uint) 
    (transaction-reference (string-ascii 64)))
```
Records payment completion with transaction reference. Requires contract owner or program creator authorization.

## Error Codes

### Authorization Errors
- **ERR-UNAUTHORIZED-ACCESS (100)**: Caller lacks required permissions
- **ERR-VERIFIER-NOT-AUTHORIZED (112)**: Verifier not authorized for skill

### Resource Errors
- **ERR-SCHOLARSHIP-NOT-FOUND (101)**: Scholarship program does not exist
- **ERR-SKILL-NOT-FOUND (102)**: Skill definition does not exist
- **ERR-APPLICATION-NOT-FOUND (105)**: Application record not found

### State Errors
- **ERR-SCHOLARSHIP-INACTIVE (107)**: Program is not active
- **ERR-DEADLINE-PASSED (110)**: Application deadline has passed
- **ERR-INSUFFICIENT-FUNDS (103)**: Recipient limit reached

### Application Errors
- **ERR-ALREADY-APPLIED (104)**: Duplicate application attempt
- **ERR-ALREADY-AWARDED (108)**: Award already granted
- **ERR-SKILL-NOT-VERIFIED (109)**: Required skill not verified
- **ERR-MINIMUM-REQUIREMENTS-NOT-MET (111)**: Eligibility requirements not satisfied
- **ERR-INVALID-PARAMETERS (106)**: Invalid function parameters

## Usage Workflow

### For Administrators

1. **Create Skills**: Register skill definitions with verification requirements
2. **Authorize Verifiers**: Grant verification authority to trusted entities
3. **Establish Programs**: Create scholarship programs with eligibility criteria
4. **Review Applications**: Evaluate submitted applications
5. **Grant Awards**: Approve qualified applicants for scholarships
6. **Record Payments**: Document payment completion with transaction references

### For Verifiers

1. **Receive Authorization**: Obtain verification rights from administrators
2. **Verify Competencies**: Certify user skills with proficiency levels and evidence
3. **Maintain Records**: Ensure accurate and auditable verification trail

### For Students

1. **Acquire Skills**: Develop competencies matching scholarship requirements
2. **Get Verified**: Have skills certified by authorized verifiers
3. **Submit Applications**: Apply to programs with verified skills and evidence
4. **Receive Awards**: Obtain scholarships upon approval

## Security Considerations

- Contract owner has ultimate administrative control
- Program creators can manage their own programs
- Verifiers are limited to authorized skills
- All state changes are recorded on-chain for transparency
- Duplicate applications and awards are prevented
- Eligibility is automatically verified before award distribution