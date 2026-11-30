# HTTP API

The public server (`pnpm api`) and the operator console (`pnpm console`) serve the same read-only
routes. Only the console adds the session and wallet routes. Every answer is JSON unless noted.

The read-only routes read the local database only. They need no key and make no chain request.

## Read-only routes

### `GET /api/overview`

Everything the overview, batches, base-chain and alert pages show.

```json
{
  "generatedAt": 1796027838,
  "services": [{ "service": "batcher", "lastSeen": 1796027818, "ageSecs": 20 }],
  "rollup": {
    "id": "vigil-1",
    "challengeWindowSecs": 3600,
    "chainId": "qorechain-diana",
    "receiptsContract": "0xced683ad4319a34873e2c1aa90d18e2fcf1af1d1",
    "inboxEntriesArchived": 52,
    "summary": {
      "batches": 41,
      "valid": 37,
      "invalid": 4,
      "finalized": 37,
      "receiptsRecorded": 36,
      "pqVerified": 41,
      "pqChecked": 41,
      "anchorsVerified": 36
    },
    "batches": [
      {
        "index": 36,
        "status": "finalized",
        "stateRoot": "29a7ab7a…",
        "entries": { "from": 52, "to": 52 },
        "submittedTime": 1795752925,
        "verdict": "valid",
        "reasons": [],
        "receipt": {
          "txHash": "47C39CA4…",
          "contract": "0xced683ad4319a34873e2c1aa90d18e2fcf1af1d1",
          "anchorCall": {
            "signer": "0x7f806b5b…",
            "layerId": "vigil-1",
            "layerHeight": "36",
            "…": "…"
          }
        },
        "pq": { "tx": "verified", "txHash": "380950D9…", "anchor": "valid" }
      },
      {
        "index": 29,
        "status": "rejected",
        "stateRoot": "eb384b84…",
        "entries": { "from": 42, "to": 45 },
        "submittedTime": 1795039302,
        "verdict": "invalid",
        "reasons": ["withdrawals_root"],
        "pq": { "tx": "verified", "txHash": "3DB238B4…", "anchor": null },
        "rejection": {
          "txHash": "A4D6ADC6…",
          "height": 10339582,
          "time": 1795039316,
          "submitter": "qor1hc3dg5…",
          "challenger": "qor1v5npus…",
          "slashedUqor": "1000000000",
          "rewardUqor": "500000000",
          "burnedUqor": "500000000",
          "seenLive": false
        }
      }
    ]
  },
  "alerts": [],
  "chain": [
    {
      "network": "testnet",
      "tip": {
        "halted": false,
        "height": 11018657,
        "measuredBlockTimeSecs": 1.464,
        "tipTime": 1796027781
      },
      "tipAvailable": true,
      "checkedAt": 1796027784,
      "sources": [
        {
          "source": "upgrade-plan",
          "available": true,
          "checkedAt": 1796027784,
          "changedAt": 1795436087
        }
      ]
    }
  ],
  "chainEvents": []
}
```

`verdict` is `valid`, `invalid`, `undecidable` or `pending`. `status` is QoreChain's: `submitted`,
`challenged`, `finalized` or `rejected`. Batches are newest first. Hashes, roots and lists are shortened
here. A batch without a recorded receipt has no `receipt` key; `pq` appears once the batch
transaction has been checked; `rejection` appears on a batch the chain rejected after an upheld
fraud proof.

### `GET /api/batches/{index}`

One batch with its full claim, the re-executed roots, earlier rejected claims at the same index, and
its inbox entries decoded.

| Field            | Meaning                                                                                                                                                                        |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `batch`          | As in the overview, plus `prevStateRoot`, `withdrawalsRoot`, `dataHash`, `submittedAtHeight`, `finalizedAtHeight`, `expectedStateRoot`, `expectedWithdrawalsRoot`, `checkedAt` |
| `rejectedClaims` | Claims at this index the chain rejected                                                                                                                                        |
| `entries`        | `{ sequence, height, poster, kind, amount, from, to, recipient, signatureValid, bytes }`                                                                                       |

`kind` is `deposit`, `transfer`, `withdrawal`, `memo` or `data`. Amounts are uqor as decimal
strings (1 QOR = 1,000,000 uqor).

### `GET /api/accounts/{account-id}`

Balance and nonce of a rollup account after every archived entry.

```json
{ "accountId": "14e8c2f8…", "balance": "4730000", "nonce": "6", "asOfEntry": 14 }
```

### `GET /api/withdrawals/{address}`

Every withdrawal request in the archived inbox that pays a base-chain address, oldest first, in the
shape of `entries` above. The address may be given as `qor1…` or `0x…`; it is checked with the
QoreChain custody kit's `validateAddress`, and `recipient` is its `qor1` form. A bad address is
refused with `400` and the kit's error code (`BAD_CHECKSUM`, `WHITESPACE`, `WRONG_PREFIX`,
`KIND_NOT_ALLOWED`, …), never guessed.

```json
{
  "recipient": "qor1…",
  "withdrawals": [
    { "sequence": 10, "kind": "withdrawal", "amount": "300000", "signatureValid": true }
  ]
}
```

A withdrawal with an invalid signature is listed but is never paid. Whether a valid one has been
paid yet is shown in the operator's wallet.

### `GET /api/rollups`

The watchtower's read-only audits of every other rollup on the testnet, as last stored.

```json
{
  "ownRollup": "vigil-1",
  "audits": [
    {
      "rollupId": "augury-oracle",
      "status": "clean",
      "reason": "",
      "vm": "qledger-v1",
      "settlement": "optimistic",
      "chainStatus": "active",
      "batches": 0,
      "matched": 0,
      "findings": [],
      "checkedAt": 1796027580
    }
  ]
}
```

`status` is `clean`, `mismatch`, `not_judgeable` or `error`, and `reason` says why. Audits are sorted by
rollup id.

### `GET /api/entries`

The 50 most recent inbox entries, newest first, in the same shape as `entries` above.

### `GET /api/session`

`{ "console": false, "signedIn": false }` on the public server.

### `GET /healthz`, `GET /metrics`

Health check, and Prometheus metrics (`vigil_batches`, `vigil_batches_finalized`,
`vigil_receipts_recorded`, `vigil_inbox_entries_archived`, `vigil_alerts_undelivered`,
`vigil_chain_height`, `vigil_chain_halted`, `vigil_chain_block_time_seconds`). The public proxy
does not expose `/metrics`.

### `GET /docs/{NAME}.md`

These documents, as `text/markdown`.

## Console routes

Every `POST` must send `content-type: application/json` and the header `x-vigil-request: 1`, which
a cross-site page cannot add. Requests without them are refused with 403 or 415.

| Route                       | Body                                                                                                  | Answer                                                                                             |
| --------------------------- | ----------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------- |
| `POST /api/session`         | `{ "password": "…" }`                                                                                 | Sets an HttpOnly, SameSite=Strict session cookie; 401 on a wrong password, 429 after five failures |
| `POST /api/siwq/challenge`  | `{ "address": "qor1…" }`                                                                              | `{ "message", "expiresAt" }`: a one-time SIWQ message for an allowed account; 400 for any other    |
| `POST /api/siwq/verify`     | `{ "message": "…", "signature": { … } }`                                                              | Sets the session cookie; 401 for a refused signature, counted towards the same lock-out            |
| `POST /api/session/logout`  | `{}`                                                                                                  | Clears the session                                                                                 |
| `GET /api/wallet`           |                                                                                                       | Balances, account, withdrawals, memos, activity                                                    |
| `POST /api/wallet/account`  | `{}`                                                                                                  | Creates the rollup account                                                                         |
| `POST /api/wallet/deposit`  | `{ "amount": "1" }`                                                                                   | `{ "hash": "…" }`                                                                                  |
| `POST /api/wallet/transfer` | `{ "to": "<account-id>", "amount": "0.5", "memo": "optional", "memoRecipient": "qor1… (with memo)" }` | `{ "hash": "…", "memoHash": "…" or null }`                                                         |
| `POST /api/wallet/withdraw` | `{ "amount": "0.3", "recipient": "optional qor1…" }`                                                  | `{ "hash": "…" }`                                                                                  |
| `POST /api/wallet/claim`    | `{}`                                                                                                  | `{ "paid": [{ "amount", "hash" }], "failed": ["reason"] }`                                         |
| `POST /api/wallet/memo-key` | `{}`                                                                                                  | `{ "hash": "…" }`                                                                                  |

Amounts are QOR as decimal strings, up to six decimal places. Errors are
`{ "error": "reason" }` with status 400 for bad input, 401 without a session and 502 when QoreChain
refused the transaction.

## Limits

Each client may make 120 requests per minute (`429` beyond). Behind a reverse proxy on the same
host, set `TRUST_PROXY=1` so the limit applies per visitor. Request bodies are limited to 16 KiB.
