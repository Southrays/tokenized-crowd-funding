# 💎 Tokenized Crowd Funding Project  

A decentralized **tokenized crowdfunding system** built with **Solidity** and deployed on the **Ethereum Sepolia Testnet**.
It allows users to **contribute ETH** toward a funding goal and receive equivalent **Kari Tokens (KARI)** as rewards.
If the **funding goal of 100 eth** is met within the **30-day duration**, the funds are automatically transferred to a **MultiSig Wallet** for secure, collective management by multiple owners.
If not met, contributors can burn their tokens to receive a refund in ETH.

---

It consists of three interlinked smart contracts that work together to create a transparent, on-chain funding and fund management process:  

1. **KariToken (`Token.sol`)** – An ERC20-style token that rewards funders.  
2. **TokenizedCrowdFunding (`TokenizedCrowdFunding.sol`)** – The main crowdfunding contract.  
3. **MultiSigWallet (`MultiSigWallet.sol`)** – A secure wallet governed by multiple owners for fund distribution and management.  

---

## 🚀 Deployment Details

| Contract | Address | Description |
|-----------|----------|-------------|
| **KariToken** | [`0x1739eeB518e869DC2Ef68Fe2c03A294D3B40278f`](https://sepolia.etherscan.io/address/0x1739eeB518e869DC2Ef68Fe2c03A294D3B40278f) | ERC20-compatible reward token |
| **TokenizedCrowdFunding** | [`0x218cDD9BE37c3F8d7340cCD31dfAB0E51a56b573`](https://sepolia.etherscan.io/address/0x218cDD9BE37c3F8d7340cCD31dfAB0E51a56b573) | Core crowdfunding logic |
| **MultiSigWallet** | [`0x574E6544Cd695fB7C60E780097268EE5E9033A1D`](https://sepolia.etherscan.io/address/0x574E6544Cd695fB7C60E780097268EE5E9033A1D) | Decentralized multi-signature fund management |

- **Network:** Ethereum Sepolia Testnet  
- **Compiler Version:** `^0.8.19`  
- **Framework:** [Foundry](https://book.getfoundry.sh/)  
- **License:** MIT  

---

## 🧩 Contract Architecture Overview

### 🔹 1. KariToken (Reward Token)
A simple ERC20-like token named **Kari (KARI)**, used to reward contributors based on the amount of ETH they fund.  

- The **TokenizedCrowdFunding** contract is assigned as the **minter**.  
- Tokens are minted 1:1 against ETH contributed (e.g., 5 ETH = 5 KARI).  
- Tokens can be **burned** during refunds to reclaim the equivalent ETH.  

**Key Features**
- `mint(address to, uint256 amount)` – Mints tokens to a user.  
- `burn(address from, uint256 amount)` – Burns tokens from a user.  
- `setMinter(address)` – Sets the authorized minter (only callable by the owner).  

---

### 🔹 2. TokenizedCrowdFunding
The core crowdfunding contract that accepts ETH contributions and rewards funders with **Kari Tokens**.  

#### 🎯 Goal  
- **Funding Target:** `100 ETH`  
- **Funding Duration:** `30 days`  
- **Fund Distribution Wallet:** The `MultiSigWallet` contract  

#### ⚙️ Workflow
1. Users send ETH directly to the contract using `fund()` or by sending ETH to the contract address.  
2. For every ETH funded, the contributor receives an equal amount of **Kari Tokens**.  
3. If the goal (`100 ETH`) is met **before the deadline**, the entire balance is released to the **MultiSigWallet**.  
4. If the goal is **not met before the 30-day deadline**, users can **refund** their ETH by burning their **Kari Tokens**.  

#### 🔑 Functions

| Function | Description |
|-----------|-------------|
| `fund()` | Allows users to contribute ETH. Mints equivalent Kari tokens. |
| `releaseFunds()` | Transfers all raised ETH to the MultiSigWallet if the goal is met before the deadline. |
| `refund()` | Refunds ETH to funders if the goal wasn’t met after 30 days. Tokens are burned. |
| `totalFunds()` | Returns the total amount of ETH raised. |
| `requiredFunds()` | Shows how much ETH is still needed to reach the goal. |
| `timeLeft()` | Displays the remaining time before the funding deadline. |

#### 🛡️ Security
- Protected by **OpenZeppelin’s ReentrancyGuard**.  
- Prevents funding after goal completion or deadline.  
- Prevents reentrancy attacks during refund and release operations.  

---

### 🔹 3. MultiSigWallet
A decentralized wallet for managing funds released from the **TokenizedCrowdFunding** contract.  

#### 👥 Ownership Rules
- **Minimum Owners:** 5  
- **Maximum Owners:** 7  
- Any withdrawal or ownership change requires **5 approvals** from existing owners.  

#### ⚙️ Workflow
1. **Owners deposit ETH** (automatically recorded).  
2. **Users can request withdrawals**, but the withdrawal will only execute if **5 owners approve**.  
3. **Owners can request to add or remove other owners**—each change also requires **5 approvals**.  
4. **Adding funds** does not require approval.  

#### 💰 Fund Management Functions

| Function | Description |
|-----------|-------------|
| `fund()` | Deposit ETH into the wallet. |
| `withdrawRequest(uint256 amount)` | Request to withdraw ETH. |
| `approveWithdraw(uint256 txIndex)` | Approve a pending withdrawal request. |
| `withdraw(uint256 txIndex)` | Execute withdrawal after enough approvals. |

#### 🧍 Owner Management Functions

| Function | Description |
|-----------|-------------|
| `requestAddOwner(address user)` | Propose adding a new owner. |
| `approveAddOwner(uint256 requestIndex)` | Approve a pending add-owner request. |
| `addOwner(uint256 requestIndex)` | Execute addition after enough approvals. |
| `requestRemoveOwner(address owner)` | Propose removing an existing owner. |
| `approveRemoveOwner(uint256 requestIndex)` | Approve a pending remove-owner request. |
| `removeOwner(uint256 requestIndex)` | Execute removal after enough approvals. |

#### 🔎 View Functions

| Function | Description |
|-----------|-------------|
| `getOwners()` | Lists all current owners. |
| `getATransaction(uint256)` | View details of a specific withdrawal request. |
| `getAllTransactionsCount()` | Returns total number of transactions. |
| `allPendingTransactions()` | Returns all uncompleted transactions. |
| `viewTransactionApprovals(uint256)` | View the number of approvals for a transaction. |
| `approvedBy(address, uint256)` | Check if a specific owner approved a transaction. |
| `checkIfOwner(address)` | Checks if an address is an active owner. |

#### 🧱 Security Features
- **ReentrancyGuard** integrated.  
- Only valid owners can approve or execute transactions.  
- Prevents single-user control of funds.  
- Ensures quorum-based governance for fund releases and ownership changes.  

---

## 🧠 How the System Works Together

1. **CrowdFunding Begins** – Contributors send ETH → receive **Kari Tokens**.  
2. **Goal Reached:**  
   - The **TokenizedCrowdFunding** contract calls `releaseFunds()`.  
   - ETH is transferred to the **MultiSigWallet**.  
3. **Goal Not Reached:**  
   - Contributors call `refund()` to burn their **Kari Tokens** and reclaim ETH.  
4. **Fund Governance:**  
   - The **MultiSigWallet** owners decide collectively how funds are utilized.  

---

## 🧪 Testing

This project uses **Foundry (Forge)** for testing and local simulation.

### Run all tests:
```bash
forge test
```

---

## 📜 Summary

| Contract | Role | Key Action |
|-----------|------|------------|
| **KariToken** | ERC20-like token | Rewards funders with tokens (mint/burn) |
| **TokenizedCrowdFunding** | Core funding logic | Handles ETH contributions, refunds, and transfers |
| **MultiSigWallet** | Secure treasury | Manages funds with multi-owner approval |

---

## 🧑‍💻 Author
**Southrays**  
