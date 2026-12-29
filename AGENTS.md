# Working on es

Blood isn't Rust. Read `blood guide language` and `blood guide std` before you write any.

| Path | Holds |
|---|---|
| `es/client.blood` | Address, credentials, errors, index calls, path encoding |
| `es/docs.blood` | Single documents and bulk |
| `es/search.blood` | Search, count, scan |
| `es/query.blood` | Functions that build queries |
| `live/` | Program that tests against a real server |

Finish with `blood check && blood lint && blood test && blood test --release --skip-tag property`, and `live/run.sh` with both servers.

- Every index name and id goes through `one_index`, `indexes` or `one_id`. Calls that write must use `one_index`: with a pattern they could reach other indexes, and OpenSearch deletes `*` without asking.
- Never put credentials in an error or in an address.
- Nothing a server answers may stop the program. Run the property test with `--seeds 200` after touching a reader.
- Don't claim support for a server version that `live/run.sh` hasn't passed on.
