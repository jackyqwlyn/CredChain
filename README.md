# CredChain

A blockchain-based credential validation protocol for skill certification and professional competency recognition through staked validator networks and reputation scoring.

## Overview

CredChain is a decentralized credential verification system built on the Stacks blockchain using Clarity smart contracts. It enables trusted issuance, validation, and management of professional credentials through a network of staked validators who build reputation over time. The protocol ensures credential authenticity and quality through economic incentives and transparent validation tracking.

## Features

- **Decentralized Credential Issuance**: Any principal can issue credentials to skill holders with customizable skill types
- **Staked Validator Network**: Validators stake STX tokens to participate in credential validation
- **Reputation Scoring System**: Dynamic reputation scores for validators based on validation activity
- **Multi-Validator Endorsement**: Credentials can be validated by multiple validators to build trust
- **Trust Score Calculation**: Automatic calculation of credential trust scores based on validator endorsements
- **Credential Revocation**: Issuers can revoke credentials when necessary
- **Validator Management**: Validators can increase stakes and deactivate their validator status
- **Transparent Validation History**: All validations are recorded on-chain with timestamps
- **Holder Credential Tracking**: Efficient tracking of all credentials per holder

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v3
- **Minimum Validator Stake**: 1,000,000 microSTX (1 STX)
- **Validation Score Range**: 1-100
- **Reputation Score Range**: 0-100
- **Initial Validator Reputation**: 100

### Data Structures

**Validators**
- Address (principal)
- Stake amount (uint)
- Reputation score (uint)
- Total validations count (uint)
- Active status (bool)

**Credentials**
- Holder address (principal)
- Skill type (string-ascii 50)
- Issuer address (principal)
- Issue block height (uint)
- Revocation status (bool)
- Validation count (uint)
- Total validator score (uint)

**Validations**
- Credential ID (uint)
- Validator ID (uint)
- Validation score (uint)
- Validation block height (uint)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js and npm (for testing)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CredChain
```

2. Navigate to the contract directory:
```bash
cd CredChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register as a Validator

To participate in credential validation, register as a validator by staking STX:

```clarity
;; Register with 2 STX stake (2,000,000 microSTX)
(contract-call? .CredChain register-validator u2000000)
;; Returns: (ok u1) - validator ID
```

### Issue a Credential

Issue a credential to a skill holder:

```clarity
;; Issue a "Blockchain Developer" credential
(contract-call? .CredChain issue-credential
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "Blockchain Developer")
;; Returns: (ok u1) - credential ID
```

### Validate a Credential

As a registered validator, endorse a credential with a validation score:

```clarity
;; Validate credential #1 with a score of 95
(contract-call? .CredChain validate-credential u1 u95)
;; Returns: (ok true)
```

### Query Credential Trust Score

Check the aggregated trust score of a credential:

```clarity
;; Get trust score for credential #1
(contract-call? .CredChain get-credential-trust-score u1)
;; Returns: (ok (some u95)) - average of all validation scores
```

### Revoke a Credential

Issuers can revoke credentials they issued:

```clarity
;; Revoke credential #1 (only issuer can call)
(contract-call? .CredChain revoke-credential u1)
;; Returns: (ok true)
```

### Increase Validator Stake

Validators can increase their stake to strengthen their position:

```clarity
;; Add 1 STX to existing stake
(contract-call? .CredChain increase-stake u1000000)
;; Returns: (ok true)
```

### Query Functions

```clarity
;; Get credential details
(contract-call? .CredChain get-credential u1)

;; Get validator details by ID
(contract-call? .CredChain get-validator u1)

;; Get validator by address
(contract-call? .CredChain get-validator-by-address 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if address is active validator
(contract-call? .CredChain is-active-validator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get holder's credential count
(contract-call? .CredChain get-holder-credential-count 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get specific credential validation
(contract-call? .CredChain get-credential-validation u1 u1)
```

## Contract Functions Documentation

### Public Functions

#### register-validator
```clarity
(define-public (register-validator (stake-amount uint)))
```
Registers the caller as a validator by staking STX tokens.

**Parameters:**
- `stake-amount`: Amount of microSTX to stake (minimum: 1,000,000)

**Returns:** `(ok validator-id)` or error

**Errors:**
- `u103`: Insufficient stake amount
- `u102`: Address already registered as validator

---

#### issue-credential
```clarity
(define-public (issue-credential (holder principal) (skill-type (string-ascii 50))))
```
Issues a new credential to a holder.

**Parameters:**
- `holder`: Principal address of the credential holder
- `skill-type`: Type/name of the skill (max 50 characters)

**Returns:** `(ok credential-id)` or error

---

#### validate-credential
```clarity
(define-public (validate-credential (credential-id uint) (validation-score uint)))
```
Validates an existing credential with a score. Only active validators can call this.

**Parameters:**
- `credential-id`: ID of the credential to validate
- `validation-score`: Score between 1-100

**Returns:** `(ok true)` or error

**Errors:**
- `u104`: Caller is not an active validator
- `u101`: Credential not found
- `u105`: Validator already validated this credential
- `u106`: Invalid validation score (must be 1-100)
- `u107`: Credential has been revoked

---

#### revoke-credential
```clarity
(define-public (revoke-credential (credential-id uint)))
```
Revokes a credential. Only the original issuer can revoke.

**Parameters:**
- `credential-id`: ID of the credential to revoke

**Returns:** `(ok true)` or error

**Errors:**
- `u101`: Credential not found
- `u108`: Caller is not the issuer
- `u107`: Credential already revoked

---

#### increase-stake
```clarity
(define-public (increase-stake (additional-stake uint)))
```
Increases the caller's validator stake.

**Parameters:**
- `additional-stake`: Amount of additional microSTX to stake

**Returns:** `(ok true)` or error

**Errors:**
- `u104`: Caller is not a validator

---

#### deactivate-validator
```clarity
(define-public (deactivate-validator))
```
Deactivates the caller's validator status while keeping stake locked.

**Returns:** `(ok true)` or error

**Errors:**
- `u104`: Caller is not a validator

---

### Read-Only Functions

#### get-credential
```clarity
(define-read-only (get-credential (credential-id uint)))
```
Retrieves credential details.

**Returns:** `(ok (some {...}))` or `(ok none)`

---

#### get-validator
```clarity
(define-read-only (get-validator (validator-id uint)))
```
Retrieves validator details by ID.

**Returns:** `(ok (some {...}))` or `(ok none)`

---

#### get-validator-by-address
```clarity
(define-read-only (get-validator-by-address (address principal)))
```
Retrieves validator details by address.

**Returns:** `(ok (some {...}))` or `(ok none)`

---

#### get-credential-validation
```clarity
(define-read-only (get-credential-validation (credential-id uint) (validator-id uint)))
```
Retrieves validation details for a specific credential-validator pair.

**Returns:** `(ok (some {...}))` or `(ok none)`

---

#### get-credential-trust-score
```clarity
(define-read-only (get-credential-trust-score (credential-id uint)))
```
Calculates the average trust score from all validations.

**Returns:** `(ok (some score))` or `(ok none)`

---

#### get-holder-credential-count
```clarity
(define-read-only (get-holder-credential-count (holder principal)))
```
Returns the number of credentials held by an address.

**Returns:** `(ok count)`

---

#### get-holder-credential
```clarity
(define-read-only (get-holder-credential (holder principal) (index uint)))
```
Retrieves a specific credential ID from a holder's credential list.

**Returns:** `(ok (some {...}))` or `(ok none)`

---

#### is-active-validator
```clarity
(define-read-only (is-active-validator (address principal)))
```
Checks if an address is an active validator.

**Returns:** `(ok true)` or `(ok false)`

---

### Private Functions

#### calculate-new-reputation
```clarity
(define-private (calculate-new-reputation (current-reputation uint) (validation-score uint)))
```
Calculates updated reputation score using weighted average (90% current, 10% new validation).

## Deployment Guide

### Development Network (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract CredChain
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Thoroughly test on testnet first

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

## Security Notes

### Stake Locking
- Validator stakes are locked in the contract upon registration
- Currently, there is no withdrawal mechanism implemented
- Validators should be aware stakes remain locked even when deactivated
- Future versions may implement stake withdrawal with time-locks

### Credential Validation
- Each validator can only validate a credential once
- Validation scores must be between 1-100 (inclusive)
- Revoked credentials cannot be validated
- Only active validators can perform validations

### Access Controls
- Only credential issuers can revoke their issued credentials
- Only registered validators can validate credentials
- Validator registration is permissionless (anyone can stake and become a validator)

### Reputation System
- Reputation scores use a weighted average: 90% existing reputation, 10% new validation
- Initial reputation starts at 100 for new validators
- Reputation scores are capped at 100
- Reputation influences validator credibility but doesn't restrict validation ability

### Best Practices

1. **For Validators:**
   - Only stake amounts you're comfortable locking long-term
   - Validate credentials honestly to build reputation
   - Monitor your reputation score regularly

2. **For Issuers:**
   - Issue credentials only for verified skills
   - Use descriptive skill types
   - Revoke credentials promptly if circumstances change

3. **For Credential Holders:**
   - Seek validation from multiple reputable validators
   - Monitor credential trust scores
   - Be aware of credential revocation status

4. **For Integrators:**
   - Always check credential revocation status before trusting
   - Consider both validation count and trust score
   - Verify validator reputation when weighing validations
   - Implement appropriate caching to minimize read-only calls

## Error Codes

- `u100`: Owner-only operation (reserved)
- `u101`: Resource not found
- `u102`: Resource already exists
- `u103`: Insufficient stake amount
- `u104`: Not a registered/active validator
- `u105`: Credential already validated by this validator
- `u106`: Invalid validation score (must be 1-100)
- `u107`: Credential has been revoked
- `u108`: Unauthorized operation

## Future Enhancements

Potential improvements for future versions:

- Stake withdrawal mechanism with time-locks
- Validator slashing for malicious behavior
- Credential expiration dates
- Multi-signature credential issuance
- Credential templates and categories
- Validator delegation
- Governance mechanisms for protocol upgrades
- Integration with decentralized identity systems
- Credential transfer mechanisms
- Advanced reputation algorithms

## License

This project's license should be specified by the repository owner.

## Contributing

Contributions are welcome. Please ensure all contributions include:
- Comprehensive tests
- Updated documentation
- Security considerations
- Backward compatibility analysis

## Support

For issues, questions, or contributions, please open an issue in the project repository.
