# 01 — Blockchain Fundamentals

The first assignment of the Saylani Blockchain Bootcamp. It explains
blockchain theory in detail, and alongside it builds a small **Block / Hash
demo contract** (`BlockchainDemo`) in Solidity that demonstrates blocks,
previous hash, nonce, mining (proof-of-work), and chain verification in real
code. The project is built with **Foundry** (not Remix), in Patrick Collins
style: with custom errors, events, and NatSpec comments.

---

## Theory: What is a blockchain?

### 1. Definition of a blockchain

A blockchain is a **distributed, append-only ledger**. That means:

- **Ledger:** Records (transactions) are entered in it, just like entries in
  a bank passbook.
- **Distributed:** This ledger does not live on a single computer/server;
  instead, every **node** (computer) on the network holds a complete copy
  of it. No single central authority (bank, company) controls it — this is
  called **decentralization**.
- **Append-only:** New records can only be added at the end. Changing or
  deleting old records is practically impossible — this property is called
  **immutability**.

### 2. Centralized vs decentralized systems

| Centralized (e.g. a bank) | Decentralized (blockchain) |
|---|---|
| Data sits with a single server/company | Data exists as a copy on every node |
| A single authority makes the decisions | The network's nodes decide by consensus |
| If the server goes down, the system stops | If one node goes down, the rest of the network keeps running |
| Records can be changed quietly | Changing a record clashes with the whole chain, and everyone finds out |
| You have to trust an intermediary institution | Trust is placed in maths/cryptography, not in any institution |

### 3. What is a block?

Data on a blockchain is stored in **blocks**. Each block typically contains:

- **Index / Block number:** The block's position in the chain (0, 1, 2, ...).
- **Timestamp:** The time the block was created.
- **Data:** The actual information. In Bitcoin/Ethereum these are transactions.
- **Previous hash:** The hash of the previous block. This is the "chain" that
  links the blocks together — hence the name *block-chain*.
- **Hash:** This block's own unique fingerprint, calculated from all of the
  block's data.
- **Nonce:** A number that is changed again and again and tried during mining
  (details below).

The very first block in the chain is called the **genesis block**. It has no
previous block, so its previous hash is set to zero (or some special value).

### 4. What is a hash function?

A hash function turns an input of any size into a **fixed-size** output.
Ethereum uses **keccak256**, which always produces a 32-byte (256-bit) hash,
whether the input is a single word or a whole book.

Important properties of a hash function:

1. **Deterministic:** The same input always produces the same output.
2. **Avalanche effect:** A tiny change in the input (even one letter) changes
   the entire hash. For example, `"Kabeer"` and `"kabeer"` will have
   completely different hashes.
3. **One-way:** Looking at a hash, finding the original input is practically
   impossible. It can only be guessed and tried (brute force).
4. **Collision resistant:** Two different inputs producing the same hash is so
   difficult that it is considered practically impossible.

These properties are what make a blockchain secure: the hash of the data is
its fingerprint — if the data changes, the fingerprint changes, and everyone
knows something is wrong.

### 5. Previous hash and immutability (being tamper-proof)

Every block stores the hash of the previous block inside itself. The result:

- Suppose someone changes the data of block number 2.
- Changing the data changes block 2's hash.
- But block 3 contains block 2's **old** hash — it will no longer match, and
  the chain will look "broken".
- To fix it, they would also have to change block 3's previous hash, which
  changes block 3's hash, then block 4, 5, ... in other words, **all blocks**
  after it would have to be rebuilt.
- And every block would also have to be **mined** again (proof-of-work),
  which takes a huge amount of computing power. On top of that, the other
  nodes hold a copy of the original chain — the network will accept only the
  longest/agreed chain.

That is why changing an old record becomes practically impossible.

### 6. Nonce, mining, and Proof-of-Work (PoW)

**Mining** is the process of solving a difficult maths puzzle in order to add
a new block to the chain:

- The network sets a **difficulty target**, for example: "the block's hash
  must be so small that it starts with this many zeros."
- The miner keeps changing the **nonce** (0, 1, 2, 3, ...) along with the
  block's data and calculating the hash, until some nonce produces a hash
  that satisfies the target condition.
- A hash cannot be predicted in advance, so it simply has to be tried — that
  is the "work". That is why it is called **Proof-of-Work**: presenting the
  correct nonce is proof that the miner really did the computing work.
- Verification, by contrast, is very easy: any node can calculate the hash
  once and check whether the condition is satisfied.

In this demo contract the difficulty is set to **2**, meaning the first 2 hex
digits of the hash must be zero — on average, a nonce is found in about 256
attempts. In real Bitcoin the difficulty is so high that the whole network
together mines one block every 10 minutes on average.

### 7. Consensus: how do nodes agree?

When every node holds a copy of the chain, the question is: who adds the new
block, and which chain will everyone accept as the real one? The method for
making this decision is called a **consensus mechanism**. Well-known methods:

- **Proof-of-Work (PoW):** Whichever miner solves the puzzle first adds the
  block (Bitcoin, old Ethereum). More computing power = more chances.
  Drawback: very high electricity usage.
- **Proof-of-Stake (PoS):** Validators stake (lock up) their coins; the system
  picks the block producer from among them. Wrongdoing can cost them their
  stake (slashing). Ethereum is now on PoS. It uses very little electricity.

General rule: the network accepts the longest (PoW) / highest-stake agreed
chain as the real one.

### 8. Public keys, private keys, and transactions

An "account" on a blockchain is created from a **key pair**:

- **Private key:** A secret number, held only by the owner. Transactions are
  given a **digital signature** with it. Whoever holds the private key owns
  the funds — if the private key is lost, the funds are gone forever.
- **Public key / Address:** Derived from the private key, and can be shown to
  everyone. People send funds to this address.
- **Transaction:** A message saying "send this many coins from my address to
  such-and-such address", carrying the sender's signature. The network
  verifies the signature to confirm the owner really sent it — without
  knowing the private key.

### 9. Ethereum, smart contracts, and gas

Bitcoin was built only for money. **Ethereum** added **smart contracts** on
top of it: programs that are deployed on the blockchain and run automatically
when their conditions are met — no intermediary institution is needed.
Solidity is Ethereum's well-known contract language, and that is what we are
learning in this bootcamp.

Every computation is paid for in **gas**, so that the network is not spammed
and nodes are compensated for their work. Gas fees are paid in ETH.

### 10. Merkle tree (briefly)

A block can contain thousands of transactions. Their hashes are hashed in
pairs until a single **Merkle root** remains, which is stored in the block
header. This allows a single transaction to be verified with just a few
hashes, without downloading the whole block.

### 11. Types of blockchains

- **Public:** Anyone can join, and everything is visible to everyone
  (Bitcoin, Ethereum).
- **Private / Permissioned:** Only authorized people can join (for example, a
  company's or a bank's internal network).
- **Consortium:** Run jointly by a few institutions.

---

## How does the contract work? (`src/BlockchainDemo.sol`)

This is not a real blockchain; it is a list of blocks inside a single contract
that demonstrates the concepts above in code:

- `struct Block` — the fields of each block: `index`, `timestamp`, `data`,
  `previousHash`, `hash`, `nonce`.
- `s_chain` — the array of all blocks. On deployment, the constructor creates
  the **genesis block** (index 0, previousHash = zero).
- `calculateHash(...)` — builds the hash of all the block's fields using
  `keccak256(abi.encodePacked(...))`.
- `mineBlock(data)` — keeps increasing the nonce from 0 and calculating the
  hash until the hash satisfies the difficulty (leading zeros) condition.
  Then it adds the block to the chain and emits the `BlockMined` event. On
  empty data, the custom error `BlockchainDemo__EmptyData` reverts.
- `isChainValid()` — checks the whole chain: every block's stored hash matches
  the recalculated hash, previousHash equals the previous block's hash, and
  every hash except the genesis block's satisfies the difficulty.
- `verifyBlock(index)`, `getBlock(index)`, `getLatestBlock()`,
  `getBlockCount()` — for reading and verifying blocks. An invalid index
  raises the `BlockchainDemo__InvalidIndex` error.

## Project structure

```
01-blockchain-fundamentals/
├── foundry.toml
├── src/BlockchainDemo.sol            # asal contract
├── test/BlockchainDemo.t.sol         # Foundry tests (10 tests)
├── script/DeployBlockchainDemo.s.sol # deploy script
└── README.md
```

No external dependency (OpenZeppelin / forge-std) was used — the tests define
a minimal `Vm` cheatcode interface themselves, and the assertions are also
hand-written.

## How to run the tests

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd 01-blockchain-fundamentals
forge test          # tamam tests
forge test -vvv     # with full detail
```

The tests check: the genesis block is created correctly, mining links a block
with the previous hash, the mined hash satisfies the difficulty, the chain
stays valid after several blocks, the hash is deterministic and changes when
the data/nonce changes, empty data and an invalid index revert, and an event
is emitted on mining.

## Viva / testing questions and answers

**Question 1: What makes a blockchain immutable (unchangeable)?**
Answer: Every block contains the previous block's hash. Change one block's
data and its hash changes, so the next block's previous hash no longer
matches. To fix it, all blocks after it would have to be mined again, and the
other nodes also hold the original copy — so a change is practically
impossible.

**Question 2: Name three important properties of a hash function.**
Answer: (1) Deterministic — the same input always gives the same output.
(2) Avalanche effect — a minor change in the input changes the whole hash.
(3) One-way — the original input cannot be recovered from the hash.

**Question 3: What is a nonce, and what does it do in mining?**
Answer: The nonce is the number the miner keeps changing and trying. The rest
of the block's data stays the same; changing only the nonce changes the hash.
The miner keeps changing the nonce until the hash satisfies the difficulty
target (leading zeros). Finding the correct nonce is the proof-of-work.

**Question 4: What is the genesis block, and what is its previous hash?**
Answer: The very first block in the chain is called the genesis block. There
is no block before it, so its previous hash is set to zero.

**Question 5: What is the difference between Proof-of-Work and Proof-of-Stake?**
Answer: In PoW, miners use computing power to solve a puzzle, and whoever
solves it first adds the block — it uses a lot of electricity (Bitcoin). In
PoS, validators stake coins and the system picks the block producer from
among them; a mistake can cost them their stake — it uses little electricity
(Ethereum).

**Question 6: What does `isChainValid()` check?**
Answer: Three things — every block's stored hash equals the hash recalculated
from its fields, every block's previousHash equals the actual previous
block's hash, and every block's hash except the genesis block's satisfies the
difficulty condition.
