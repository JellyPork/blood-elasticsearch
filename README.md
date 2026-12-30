# es

[![BloodPkg](https://bloodpkg.org/badge/jellypork/blood-elasticsearch.svg)](https://bloodpkg.org/pkg/jellypork/blood-elasticsearch/)

A client for [Elasticsearch](https://www.elastic.co/elasticsearch) and [OpenSearch](https://opensearch.org) in [Blood](https://github.com/anomalyco/blood). It stores documents, one by one or in bulk, searches them with typed results, and reads whole indexes page by page.

This is experimental, and Blood is pre-alpha. HTTPS goes through Blood's own TLS, which nobody has audited. This is an independent project, with no relation to Elastic or the OpenSearch project.

## Install

Your program needs this package and Blood's own `http`, and Blood wants your approval for what each
package may do. Add this to your root `package.blood`, or put the `grants` in `workspace.blood` if you have one:

```blood
    caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler, .Stdio]
    grants: [
        Grant { via: ["http", "schedule"], caps: [.Clock] }
        Grant { via: ["http", "tls"], caps: [.Fs] }
        Grant { via: ["http", "tls.io"], caps: [.Fs, .Net] }
    ]
```

Then:

```sh
blood pkg add http --caps Clock,Fs,Net,Process,Random,Scheduler
blood pkg add github:JellyPork/blood-elasticsearch@v0.1.0 --path es --caps Clock,Fs,Net,Process,Random,Scheduler
blood pkg lock
```

## Use

```blood
namespace app

@derive(std.Json)
struct Book { title: str, year: u64 }

fn recent(c: es.Client) -> Vec<str> needs { http.Client } fails { es.Error } {
    c.put("books", "dune", Book { title: "Dune", year: 1965 }, refresh: .Wait)?
    let query = es.Bool {
        must: [es.match_text("title", "dune")],
        filter: [es.range("year", gte: .Some(es.json(1960u64)))],
    }.query()
    let found = c.search<Book>("books", query: .Some(query), size: 20)?
    let titles: Vec<str> = []
    for hit in found.hits { titles.push(hit.source.title.clone()) }
    titles
}

pub fn main() fails { es.Error, std.sys.IoError } {
    provide { http.Client.Host } {
        let c = es.Client.new("https://search.example.com:9200", auth: .ApiKey { key: "..." })?
        for title in recent(c)? { std.sys.Stdio.write_out("$title\n")? }
    }
}
```

The package never opens a connection by itself. It uses the `http.Client` you provide, so timeouts, retries and tests work as in any program that uses Blood's `http`. `http.Client.Host` refuses `http://` and private addresses. For a server on your machine or your own network, provide this:

```blood
provide {
    std.sys.Host, std.tasks.PoolTasks, http.DnsLookup,
    http.Client.Reactor(http.ClientReactorConfig { allow_http: true, allow_private_ips: true })
} { ... }
```

Over `http://` the password or key travels in the clear.

## What it has

| Call | What it does |
|---|---|
| `put`, `add`, `create` | Store a document: with your id, with one from the server, or only if the id is free |
| `get`, `update`, `delete` | Read, change some fields, delete |
| `bulk` | Sends many writes from an `es.Bulk`, and tells which ones failed |
| `search`, `count` | Search with filters, sorting, aggregations and highlighting |
| `scan` | Reads every match in pages |
| `create_index`, `delete_index`, `index_exists`, `refresh`, `info` | Manage indexes |
| `request` | Sends anything else, and gives back the status and the text |

The functions that build queries, such as `term`, `range` and `match_text`, return a `std.json.Value`. For a query without a function, build the value with `es.object` and `es.json`. Text from your users is safe inside any of them.

Reading a whole index:

```blood
let pages = c.scan<Book>("books", size: 1000)?
defer pages.close()
while pages.next()? is .Some(hits) {
    for hit in hits { ... }
}
```

## Good to know

- `get` returns `None` for a missing document. A missing index is an error.
- `bulk` can succeed while some of its writes fail, so check `failures`.
- To avoid overwriting someone else's change, pass the `seq_no` and `primary_term` you read as `if_match`. If the document changed since, you get an `es.Error.Server` with status 409.
- Calls that write take the name of one index and refuse patterns such as `logs-*`. `search`, `count`, `scan` and `refresh` accept them.
- `total` stops at 10,000 unless you ask for `exact_total`.
- `partial` is true when part of the index didn't answer. `scan` fails in that case.
- `scan` uses the scroll API, because it works the same on both servers. Elastic's serverless service doesn't have it.

It talks to one address, so use a load balancer for a cluster with several nodes. It doesn't compress requests, sign them for AWS, or have functions for vectors, ES|QL or index templates; `request` can send the last three.

## Tests

`blood test` runs without a server. `live/run.sh` runs every call against real ones, including ids full of symbols and 100,000 documents:

```sh
live/run.sh "http://127.0.0.1:9200 elastic PASSWORD" "http://127.0.0.1:9201"
```

It passed on 2026-12-29 with Elasticsearch 9.6.0 and OpenSearch 3.10.1, on Linux x86-64 with Blood 0.0.26. I haven't tried older servers, or a server over HTTPS.

## License

MIT
