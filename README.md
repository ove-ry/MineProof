# MineProof

Tokenizes mineral batches with on-chain origin verification, ensuring ethical sourcing and transparency in the mineral supply chain.

## Overview

MineProof is a Clarity smart contract deployed on the Stacks blockchain that provides a decentralized solution for tracking and verifying the ethical sourcing of mineral batches. Each mineral batch is tokenized as an NFT (Non-Fungible Token), creating an immutable record of origin, verification status, and ownership history.

## Features

- **Mineral Batch Tokenization**: Each mineral batch is minted as a unique NFT with comprehensive metadata including origin country, region, mineral type, weight, and extraction date.
- **On-Chain Origin Verification**: Immutable storage of mineral origin data ensures transparency and prevents tampering with sourcing information.
- **Multi-Verifier System**: Registered verifiers can independently approve or reject mineral batches, establishing trust through decentralized verification.
- **Ownership Tracking**: Complete ownership history is maintained on-chain, enabling full supply chain traceability.
- **Metadata Hash Storage**: Support for off-chain documentation through metadata hash storage (32-byte buffer for IPFS/Arweave hashes).
- **Batch Status Management**: Clear status lifecycle (pending, verified, rejected, transferred) for each mineral batch.

## Technical Specifications

| Specification | Details |
|--------------|---------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Standard | NFT (Non-Fungible Token) |
| Contract Version | 1.0.0 |

### Data Structures

**Mineral Batch Record**
- `origin-country`: Country of extraction (string-ascii 64)
- `origin-region`: Region of extraction (string-ascii 128)
- `mineral-type`: Type of mineral (string-ascii 64)
- `weight-kg`: Weight in kilograms (uint)
- `extraction-date`: Timestamp of extraction (uint)
- `registered-by`: Principal who registered the batch
- `registration-block`: Block height at registration
- `status`: Current status (0=pending, 1=verified, 2=rejected, 3=transferred)
- `verification-count`: Number of verifications received
- `metadata-hash`: Hash of off-chain metadata (buff 32)

**Verifier Record**
- `name`: Verifier name (string-ascii 64)
- `organization`: Organization name (string-ascii 128)
- `registered-at`: Block height at registration
- `is-active`: Active status (bool)
- `verifications-count`: Total verifications performed

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action restricted to contract owner |
| u101 | `err-not-authorized` | Caller not authorized for this action |
| u102 | `err-batch-not-found` | Specified batch does not exist |
| u103 | `err-batch-already-exists` | Batch ID already registered |
| u104 | `err-invalid-status` | Invalid batch status for operation |
| u105 | `err-verifier-not-registered` | Verifier not found in registry |
| u106 | `err-already-verified` | Verifier already verified this batch |
| u107 | `err-invalid-input` | Invalid input parameters |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-username/MineProof.git
cd MineProof
```

2. Install dependencies:
```bash
cd MineProof_contract
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Start local development console:
```bash
clarinet console
```

## Usage Examples

### Register a Mineral Batch

Register a new mineral batch with origin details:

```clarity
(contract-call? .MineProof register-batch
    "Democratic Republic of Congo"
    "North Kivu Province"
    "Coltan"
    u5000
    u1705000000
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
)
```

### Register a Verifier (Contract Owner Only)

Add a new authorized verifier:

```clarity
(contract-call? .MineProof register-verifier
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    "John Smith"
    "Ethical Mining Certification Board"
)
```

### Verify a Batch (Verifier Only)

Approve or reject a pending mineral batch:

```clarity
;; Approve a batch
(contract-call? .MineProof verify-batch
    u1
    true
    "Origin documentation verified. Meets ethical sourcing standards."
)

;; Reject a batch
(contract-call? .MineProof verify-batch
    u2
    false
    "Missing extraction permits. Unable to verify origin claims."
)
```

### Transfer Batch Ownership

Transfer a verified batch to a new owner:

```clarity
(contract-call? .MineProof transfer-batch
    u1
    'SP3FGQ8Z7JY9BWYZ5WM53E0M9NK7WHJF0691NZ159
)
```

### Query Batch Information

```clarity
;; Get full batch details
(contract-call? .MineProof get-batch u1)

;; Get batch origin only
(contract-call? .MineProof get-batch-origin u1)

;; Get batch status name
(contract-call? .MineProof get-batch-status-name u1)

;; Check if batch is verified
(contract-call? .MineProof is-batch-verified u1)

;; Get batch owner
(contract-call? .MineProof get-batch-owner u1)
```

### Query Ownership History

```clarity
;; Get ownership history count
(contract-call? .MineProof get-ownership-history-count u1)

;; Get specific ownership history entry
(contract-call? .MineProof get-ownership-history-entry u1 u0)
```

## Contract Functions Documentation

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-batch` | origin-country, origin-region, mineral-type, weight-kg, extraction-date, metadata-hash | Registers a new mineral batch and mints an NFT |
| `register-verifier` | verifier (principal), name, organization | Registers a new verifier (owner only) |
| `deactivate-verifier` | verifier (principal) | Deactivates an existing verifier (owner only) |
| `verify-batch` | batch-id, is-approved, verification-notes | Verifies or rejects a pending batch (verifier only) |
| `transfer-batch` | batch-id, new-owner | Transfers verified batch ownership |
| `update-batch-metadata` | batch-id, new-metadata-hash | Updates batch metadata hash (owner only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-batch` | batch-id | Full batch details or none |
| `get-batch-owner` | batch-id | Current owner principal or none |
| `get-verifier` | verifier (principal) | Verifier details or none |
| `is-active-verifier` | verifier (principal) | Boolean indicating active status |
| `get-batch-verification` | batch-id, verifier | Verification record or none |
| `get-batch-status-name` | batch-id | Status as string ("pending", "verified", "rejected", "transferred") |
| `get-total-batches` | none | Total number of registered batches |
| `get-total-verified-batches` | none | Total number of verified batches |
| `get-ownership-history-entry` | batch-id, index | Ownership record at index |
| `get-ownership-history-count` | batch-id | Number of ownership transfers |
| `is-batch-verified` | batch-id | Boolean indicating verification status |
| `get-batch-origin` | batch-id | Origin details (country, region, extraction-date) |

## Deployment Guide

### Local Development (Clarinet)

1. Start the Clarinet console:
```bash
cd MineProof_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`:
```toml
[network]
name = "testnet"
stacks_node_rpc_address = "https://stacks-node-api.testnet.stacks.co"

[accounts.deployer]
mnemonic = "<your-testnet-mnemonic>"
```

2. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/testnet.yaml --network testnet
```

### Mainnet Deployment

1. Configure your deployment settings in `settings/Mainnet.toml`:
```toml
[network]
name = "mainnet"
stacks_node_rpc_address = "https://stacks-node-api.stacks.co"

[accounts.deployer]
mnemonic = "<your-mainnet-mnemonic>"
```

2. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/mainnet.yaml --network mainnet
```

**Important**: Ensure you have sufficient STX for transaction fees before deploying to mainnet.

## Security Considerations

### Access Control

- **Contract Owner**: Only the deploying address can register and deactivate verifiers. This role cannot be transferred.
- **Verifiers**: Only registered and active verifiers can approve or reject batches. Verifiers cannot verify the same batch twice.
- **Batch Owners**: Only the current NFT holder can transfer ownership or update metadata.

### Verification Integrity

- Batches can only be verified when in "pending" status
- Once verified or rejected, the status change is permanent (except for transfer)
- Each verifier can only submit one verification per batch, preventing duplicate approvals

### Data Immutability

- Origin data (country, region, mineral type, extraction date) is immutable after registration
- All ownership transfers are permanently recorded in the ownership history
- Verification records cannot be modified after submission

### Best Practices

1. **Verifier Selection**: Carefully vet verifiers before registration. Deactivate compromised or unreliable verifiers immediately.
2. **Metadata Storage**: Store comprehensive batch documentation off-chain (IPFS/Arweave) and include the hash in the metadata-hash field.
3. **Input Validation**: The contract validates inputs but callers should also validate data before submission.
4. **Monitor Events**: Track contract activity for suspicious patterns or unauthorized access attempts.

### Known Limitations

- Single verifier approval/rejection determines final batch status (consider implementing multi-sig verification for higher security requirements)
- Contract owner cannot be changed after deployment
- No built-in upgrade mechanism; new versions require new deployments

## Project Structure

```
MineProof/
├── README.md
├── .gitignore
└── MineProof_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── MineProof.clar
    ├── tests/
    ├── settings/
    ├── package.json
    ├── tsconfig.json
    └── vitest.config.js
```

## Testing

Run the test suite:

```bash
cd MineProof_contract
npm test
```

Or using Clarinet directly:

```bash
clarinet test
```

## License

This project is open source. See the LICENSE file for details.

## Contributing

Contributions are welcome. Please submit issues and pull requests to the project repository.
