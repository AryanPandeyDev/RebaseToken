# CCIP Rebase Token

Cross-chain rebase token protocol built with Foundry, Chainlink CCIP, and OpenZeppelin.

Users deposit ETH into a vault and receive `RebaseToken` (`RBT`). The token balance increases over time using a per-user linear interest rate model. Tokens can be bridged across chains through CCIP while preserving the user interest-rate context.

## Contracts

- `src/RebaseToken.sol`
	- ERC20 with rebasing balance view logic.
	- Owner-controlled global interest rate that can only decrease.
	- Mint/burn restricted via `MINT_AND_BURN_ROLE` (vault and pool).
- `src/Vault.sol`
	- Accepts ETH deposits.
	- Mints `RBT` at the current protocol interest rate.
	- Burns `RBT` on redeem and returns ETH.
- `src/RebaseTokenPool.sol`
	- CCIP token pool implementation.
	- Burns on source chain and mints on destination chain.
	- Sends user interest-rate data in CCIP pool payload to keep behavior consistent across chains.

## Repository Layout

- `src/`: protocol contracts
- `test/`: Foundry tests (`RebaseToken.t.sol`, `CrossChain.t.sol`)
- `script/`: deployment and operational scripts
	- `Deployer.s.sol`
	- `ConfigurePool.s.sol`
	- `BridgeToken.s.sol`

## How It Works

1. User deposits ETH into `Vault.deposit()`.
2. Vault reads current protocol interest rate from `RebaseToken`.
3. Vault mints `RBT` for the user with that user-specific rate snapshot.
4. `RebaseToken.balanceOf(user)` returns principal plus accrued linear interest since last update.
5. When bridging, `RebaseTokenPool.lockOrBurn()` burns on source, encodes user rate in CCIP data, and `releaseOrMint()` mints on destination using the same user rate.

## Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- Git submodules initialized (this repo uses `lib/` dependencies)
- RPC endpoints for forked cross-chain tests

## Setup

1. Install dependencies/submodules:

```bash
git submodule update --init --recursive
```

2. Build contracts:

```bash
forge build
```

3. Configure RPC endpoints.

This project expects endpoint aliases in `foundry.toml` for fork-based tests (`eth`, `arb`, and optionally `zksync`). You can update them there or override at runtime with your own values.

4. Optional environment variable for broadcast scripts:

```bash
export PRIVATE_KEY=<your_private_key>
```

On PowerShell:

```powershell
$env:PRIVATE_KEY="<your_private_key>"
```

## Testing

Run full test suite:

```bash
forge test -vv
```

Run only rebase/vault unit tests:

```bash
forge test --match-contract RebaseTokenTest -vv
```

Run cross-chain fork tests:

```bash
forge test --match-contract CrossChainTest -vv
```

Generate gas snapshot:

```bash
forge snapshot
```

## Scripts

### 1. Deploy token + pool

Deploys `RebaseToken` and `RebaseTokenPool`, grants pool mint/burn role, and registers pool in CCIP token admin registry.

```bash
forge script script/Deployer.s.sol:TokenAndPoolDeployer \
	--rpc-url <rpc_alias_or_url> \
	--private-key $PRIVATE_KEY \
	--broadcast
```

### 2. Deploy vault

Deploys `Vault` and grants vault mint/burn role on the token.

```bash
forge script script/Deployer.s.sol:VaultDeployer \
	--sig "run(address)" <rebase_token_address> \
	--rpc-url <rpc_alias_or_url> \
	--private-key $PRIVATE_KEY \
	--broadcast
```

### 3. Configure cross-chain pool mapping

Applies chain updates for a local pool to trust a remote pool/token pair.

```bash
forge script script/ConfigurePool.s.sol:ConfigurePoolScript \
	--sig "run(address,uint64,address,address,bool,uint128,uint128,bool,uint128,uint128)" \
	<local_pool> \
	<remote_chain_selector> \
	<remote_pool> \
	<remote_token> \
	false 0 0 false 0 0 \
	--rpc-url <rpc_alias_or_url> \
	--private-key $PRIVATE_KEY \
	--broadcast
```

### 4. Bridge tokens with CCIP

Bridges tokens through router using LINK as fee token.

```bash
forge script script/BridgeToken.s.sol:BridgeTokensScript \
	--sig "run(address,uint64,address,uint256,address,address)" \
	<receiver> \
	<destination_chain_selector> \
	<token_to_send> \
	<amount> \
	<link_token> \
	<router> \
	--rpc-url <rpc_alias_or_url> \
	--private-key $PRIVATE_KEY \
	--broadcast
```

## Notes and Caveats

- `CrossChainTest` uses forked networks plus `CCIPLocalSimulatorFork`; valid RPC endpoints are required.
- Vault redemptions require sufficient ETH liquidity in `Vault` to cover principal plus accrued interest.
- Interest rate updates are intentionally one-way (can only decrease) to avoid increasing promised yield for existing principal snapshots.

## Useful Commands

```bash
forge fmt
forge clean
forge test -vvv
```

## Acknowledgements

- [Foundry](https://book.getfoundry.sh/)
- [Chainlink CCIP](https://docs.chain.link/ccip)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts)
