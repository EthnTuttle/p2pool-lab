# Validation record

Environment: Linux x86_64, Nix 2.33.1. Initial validation: 2026-11-16.
Dependency refresh validation: 2026-12-21.

## Dependency refresh (2026-12-21)

Updated pins:

- nixpkgs `1fbe61b5b2777efca71359c92e61e1a638760997` (nixos-26.11; rustc
  1.99.1, Python 3.14.10).
- rbitcoin v0.10.3 (`9de2ab1509bf7dd53b3833e6b7c4becbe8f671ba`).
- P2Poolv2 v0.21.0 (`66c0c0f95dda987fb0a1e6f91c90dc4070f5aeb5`).
- BDK CLI (`0e7a6873094a3c8191c107bfc1ddb52a72f8635b`) with the rebased
  `patches/bdk-testnet5-wallet.patch`.
- Python: pyzmq 27.3.0, qrcode 8.3.1, embit 0.8.0.

Checks actually run on x86_64-linux:

- `nix build .#dashboard .#bdk .#p2pool .#rbitcoin` passes; the BDK build runs
  its 34 unit tests successfully.
- The assembled runtime `nix build` passes, and `nix flake check` passes.
- `nix develop -c python -m unittest discover -s tests -p 'test_*.py' -v`:
  104 tests passing.
- The new BDK binary loaded a copy of the existing live testnet5 wallet state,
  synced against the live Electrum server, and returned the existing balance
  and patched transaction fields (`received`, `sent`, `fee`, `chain_position`).
- The new P2Poolv2 binary migrated a copy of the live 2.3 GB store to schema
  version 2, rekeying 276,119 blocks/transactions by wtxid, and reported
  `Store schema version: 2` through `p2poolv2_cli db version`.
- On that copied state with a copied rbitcoin node, the P2Poolv2 API returned
  401 without credentials and 200 with the generated Basic auth credentials.
  Chain identity (genesis `69836c98...` on the pool and
  `00000000000008c1...` on rbitcoin), Stratum subscribe/authorize/job
  delivery, and a no-PoW block proposal at height 9848 all passed; rbitcoin
  accepted the proposed block.
- rbitcoin 0.10.3 still reports `getnetworkinfo.version` 190000 by default,
  while P2Poolv2 requires 290000. The rendered `rbitcoin.conf` now sets
  `rpc_client_version=290000`, verified in the copied stack.
- P2Poolv2 warns that rbitcoin does not report `blockreservedweight` and
  recommends setting it to 104000; rbitcoin 0.10.3 has no such option and
  starts without it in this lab.

The schema v2 migration is irreversible. Back up `data/p2pool-testnet5.db`
before upgrading a live node. P2Poolv2 0.21.0 still does not expose wallet
share-sending or trading commands.

## Initial validation checks (2026-11-16)

- Python application tests: 39 passing, including payment replay/concurrency,
  history migration, fleet aggregation, persistent inventory, duplicate adds,
  private-subnet restrictions, and firmware-aware action routing.
- Nix-packaged dashboard builds successfully; its tests run during the build.
- Flake outputs evaluate for x86_64-linux and aarch64-linux.
- The NixOS module evaluation check passes.
- Python static checks pass and Gitleaks reports no secrets in the starter tree.
- The portable dashboard is deployed against an existing live testnet5 lab.
- Browser checks pass for desktop and phone layouts, fleet/per-device selection,
  wallet receive/preview flows, and LAN discovery.
- A live discovery scan found two AxeOS devices. Adding an existing device did
  not create a duplicate.
- Existing BDK software signing was verified using a synthetic input; no test
  payment was broadcast. The wallet UI's broadcast behavior is tested with mocks.
- Fresh-state initialization preserves wallets and RPC credentials on a second
  run. The Nix-packaged launcher was exercised with revision-matched, locally
  built native executables on isolated ports: Bitcoin synced, the P2Pool share
  chain synced, and Stratum subscribe/authorize/job delivery passed. The temporary
  stack then shut down cleanly. This is distinct from validating the native Nix
  derivations below.

## Native Nix validation completed

- `nix build .#rbitcoin .#p2pool .#bdk` passes on x86_64-linux.
- `nix flake check` passes, including Python tests, BDK binary unit tests, and
  NixOS module evaluation.
- `nix build` produces the assembled runtime and its wrapped CLI.
- The assembled runtime was launched with an otherwise empty environment and
  only its Nix-provided executables. On isolated test state/ports, Bitcoin RPC,
  Stratum subscription/authorization/job delivery, P2Pool explorer assets, the
  dashboard, and BDK wallet loading passed. Its temporary processes were stopped.

Upstream BDK test helpers' automatic Core/Electrs downloads are disabled for the
offline binary-unit-test build. The checks do not start these helper daemons.
The full rbitcoin and P2Pool upstream test suites are not run by the package build.

## Not established by these checks

- Independent two-builder byte-for-byte agreement.
- Native execution on aarch64-linux.
- A NixOS VM deployment or deployment on a freshly installed remote machine.
- A funded end-to-end wallet payment from this UI.
