# Envelope Budgeting System - Clarity Smart Contract

A robust, production-ready smart contract for managing personal budgets using the envelope budgeting method on the Stacks blockchain.

## Overview

The Envelope Budgeting System allows users to create budget categories (envelopes), allocate funds, track spending, and maintain complete transaction history. Each user can manage multiple independent envelopes with full audit trails.

## Features

- ✅ **Create Envelopes** - Initialize budget categories with custom names and initial allocations
- ✅ **Add Funds** - Dynamically increase envelope budgets
- ✅ **Spend Tracking** - Deduct spending with automatic balance validation
- ✅ **Balance Queries** - Check available funds and spending percentages
- ✅ **Transaction History** - Complete audit trail with timestamps and transaction types
- ✅ **Admin Controls** - Reset envelopes (contract owner only)
- ✅ **Input Validation** - Comprehensive error handling and duplicate prevention

## Contract Functions

### Public Functions (State-Changing)

#### `create-envelope`
Creates a new budget envelope for the caller.

**Parameters:**
- `name` (string-ascii 32): Envelope name (1-32 characters)
- `initial-budget` (uint): Initial budget allocation (must be > 0)

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .envelope-budget create-envelope "Groceries" u5000)
