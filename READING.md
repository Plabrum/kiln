# kiln — Reading List

## How this list is organized

[PHILOSOPHY.md](PHILOSOPHY.md) rests on three **pillars**, the three claims
that make kiln different:

1. **The database lives in the app.** No separate database server: kiln is
   compiled *with* the application, so query and business logic are one program.
2. **The polyglot stack is accidental.** Postgres + Redis + ClickHouse + a vector
   DB exist because of how infrastructure is built and sold, not because the data
   needs them. One logical dataset can have many physical forms.
3. **Compile intent, don't flatten it.** Like MLIR keeping high-level meaning so it
   can target a GPU, kiln keeps the app's intent so it can target the right
   storage: rows, columns or a vector index.

The sections fall into three categories:

| Category | Sections | What it's for |
|---|---|---|
| **A. The ideas** | 1–6 | Why kiln should exist: its closest relatives, and prior art for each pillar |
| **B. Transactions and scale** | 7–9 | The hard design questions: concurrency, scaling out, invariants |
| **C. How to build it** | 10 | Database fundamentals the spikes will need |

Each entry says what to take from it and, where relevant, where kiln differs.

📺 watch · 🎧 listen · 📄 read

---

# A. The ideas

## 1. Start here: kiln's closest relatives

1. 📺📄 **Turning the Database Inside Out**, Martin Kleppmann (Strange Loop 2014).
   Caches, search indexes and analytics stores are all derived views of one log of
   facts. This is "one truth, many forms," argued a decade early.
   [Edited transcript + video](https://martin.kleppmann.com/2015/03/04/turning-the-database-inside-out.html)
   · [Strange Loop page](https://thestrangeloop.com/2014/turning-the-database-inside-out-with-apache-samza.html)
2. 📄 **Rama**, Red Planet Labs. Probably kiln's closest living relative: one
   platform replacing the database + cache + queue stack. Its views ("PStates") can be any
   data structure, and you commit to the platform to get that.
   [Learn Rama](https://redplanetlabs.com/learn-rama) ·
   [Twitter-scale Mastodon in ~10k lines](https://redplanetlabs.com/mastodon-clone)
   (the "100x less code" claim is the company's own).
   *Kiln differs:* Rama is a distributed JVM platform; kiln is a compiler and
   library inside one Mojo app.
3. 📄 **SpacetimeDB.** The mirror image of kiln: it puts the application *inside the
   database* (modules run as WebAssembly), while kiln puts the database inside the
   application. [What is SpacetimeDB?](https://spacetimedb.com/docs/intro/what-is-spacetimedb)
   · [Key architecture](https://spacetimedb.com/docs/intro/key-architecture)

## 2. The database lives in the app (pillar 1)

- 📺 **Deconstructing the Database**, Rich Hickey (2012, 48 min). Takes the
  monolithic DB apart into transactions, storage and query, then rebuilds it as
  Datomic, where queries run in the application process.
  [InfoQ video](https://www.infoq.com/presentations/Deconstructing-Database)
  · [Transcript](https://gist.github.com/HerbCaudill/acf2294dac8e87e24f550715b6991035)
  · Related: [The Database as a Value](https://thestrangeloop.com/2012/the-database-as-a-value.html)
- 📄 **Appropriate Uses for SQLite.** "SQLite does not compete with client/server
  databases. SQLite competes with fopen()." A good frame for "library, not server."
  [sqlite.org/whentouse](https://www.sqlite.org/whentouse.html)
- 📄 **Why DuckDB.** The in-process argument for analytics: no sockets, no
  copying, queries run directly on the host's data.
  [duckdb.org/why_duckdb](https://duckdb.org/why_duckdb)
  *Kiln differs:* both still take SQL strings, so the query stays opaque to
  the app's compiler.
- 📄 **Mnesia** (Erlang/OTP). A distributed database built into the language
  runtime, storing native Erlang terms. Old proof that there need be no impedance
  mismatch. [User's Guide intro](https://erlang.org/doc/apps/mnesia/mnesia_chap1)

## 3. The polyglot stack is accidental (pillar 2)

- 🎧📄 **Out of the Tar Pit**, Ben Moseley & Peter Marks (2006). Essential vs
  accidental complexity, with state as the main source of the latter. The
  Postgres + Redis + ClickHouse sync pipeline is accidental complexity.
  [Future of Coding podcast episode](https://omny.fm/shows/future-of-coding/out-of-the-tar-pit-by-ben-moseley-and-peter-marks)
  · [Summary](https://kmdouglass.github.io/posts/summary-out-of-the-tar-pit)
  (I couldn't verify a stable link to the PDF; search the title.)
- 📄 **Rails is omakase**, DHH (2012), and the **Rails Doctrine**. Commit
  to someone else's choices and get freedom back. That's kiln's principle 5, from
  the web-framework world. [Rails is omakase](https://dhh.dk/2012/rails-is-omakase.html)
  · [The Rails Doctrine](https://rubyonrails.org/doctrine)
- 📄 **Local-first software**, Kleppmann, Wiggins, van Hardenberg, McGranaghan
  (Ink & Switch, 2019). Data lives with the app, not on a distant server. It's about
  client apps, but it bears on our open question of where the data lives.
  [Essay](https://inkandswitch.com/local-first/)

## 4. Model the world, not the data

- 📄 **Palantir Foundry Ontology.** Data sources are mapped onto objects, properties
  and links (the nouns), changed through actions (the verbs). That's the model
  kiln wants programmers to write, with storage left to kiln.
  [Why create an Ontology?](https://www.palantir.com/docs/foundry/ontology/why-ontology)
  · [Core concepts](https://palantir.com/docs/foundry/ontology/core-concepts/)
  · [Overview](https://palantir.com/docs/foundry/ontology/overview/)
  *Kiln differs:* Foundry's ontology is a layer *over* existing data platforms;
  in kiln the model *is* the schema, and the compiler decides the storage.

## 5. Compile intent, don't flatten it (pillar 3)

- 📄 **MLIR: A Compiler Infrastructure for the End of Moore's Law**, Lattner et
  al. (2020). Dialects and progressive lowering: the argument section 3 of the
  philosophy borrows. [arXiv 2002.11054](https://arxiv.org/abs/2002.11054)
- 📄 **Democratizing AI Compute, Part 8: What about MLIR?**, Chris Lattner
  (2025). MLIR's history and what it did and didn't fix, from its creator.
  [Modular blog](https://www.modular.com/blog/democratizing-ai-compute-part-8-what-about-the-mlir-compiler-infrastructure)
- 📄 **Efficiently Compiling Efficient Query Plans for Modern Hardware**, Thomas
  Neumann (VLDB 2011). HyPer compiles queries to machine code via LLVM and beats
  interpreting them. [PDF](https://event.cwi.nl/lsde/papers/hyper.pdf) ·
  [The Morning Paper summary](https://blog.acolyer.org/2016/05/23/efficiently-compiling-efficient-query-plans-for-modern-hardware/)
  · 10-year retrospective: [Evolution of a Compiling Query Engine](https://www.vldb.org/pvldb/vol14/p3207-neumann.pdf)
  *Kiln differs:* HyPer compiles *SQL at runtime*; kiln compiles *application
  code at build time*.
- 📄 **LINQ.** Queries written in the host language and type-checked by its
  compiler. But providers translate them back into SQL, which is exactly the
  flattening kiln avoids. [Overview](https://learn.microsoft.com/dotnet/csharp/linq)
- 📄 **Mojo GPU fundamentals.** How Mojo compiles one function for another
  device (`DeviceContext`, `enqueue_function`). It's the model for treating storage
  as a target. [Mojo manual](https://docs.modular.com/mojo/manual/gpu/fundamentals)
- 📄 **Halide**, Ragan-Kelley et al. (PLDI 2013). Separates the algorithm (what)
  from the schedule (how). A possible model for letting users override kiln's
  physical plan. [PDF](https://people.csail.mit.edu/jrk/halide-pldi13.pdf)

## 6. Compiling the app and its data access together (Alvin Cheung)

- 📄 **Automatic Partitioning of Database Applications (Pyxis)**, Cheung, Madden
  et al. (VLDB 2012). Analyzes application code and decides automatically which
  parts run on the app server and which inside the database, cutting round trips
  and data transfer: up to 3x lower latency on TPC-C and TPC-W. The closest
  academic precedent for one compiler seeing both the app and its queries.
  [Paper page](https://people.csail.mit.edu/akcheung/papers/vldb12.html)
  · [arXiv](https://arxiv.org/pdf/1208.0271)
- 📄 **Optimizing Database-Backed Applications with Query Synthesis (QBS)**,
  Cheung, Solar-Lezama, Madden (PLDI 2013). Reads ORM loop code, works out what
  it computes, and rewrites it as a query. It's a compiler fixing the
  "100 lazy queries and a lookup dict" pattern automatically.
  [Paper page](https://people.csail.mit.edu/akcheung/papers/pldi13.html)
  · [PDF](https://homes.cs.washington.edu/~akcheung/papers/pldi13.pdf)
  *Kiln differs:* both recover intent *after* it's been flattened into
  ORM calls and SQL; kiln aims never to flatten it.

---

# B. Transactions and scale

## 7. Why traditional OLTP engines are slow

- 📄 **OLTP Through the Looking Glass, and What We Found There**, Harizopoulos,
  Abadi, Madden, Stonebraker (SIGMOD 2008). They profiled a conventional engine
  and found most of its time goes to buffer management, locking, latching and
  logging, not useful work; stripping that overhead was about a 20x difference.
  The evidence behind "why have MVCC at all?"
  [PDF](https://faculty.cc.gatech.edu/~jarulraj/courses/4420-s19/papers/02-inmemory/hstore-lookingglass.pdf)
- 📄 **The End of an Architectural Era (It's Time for a Complete Rewrite)**,
  Stonebraker et al. (VLDB 2007). One-size-fits-all databases "excel at
  nothing"; specialized, in-memory, serially executing engines (H-Store) win by
  orders of magnitude. [PDF](https://www.cs.princeton.edu/courses/archive/fall10/cos597B/papers/hstore-vldb07.pdf)
- 📄 **Scalability! But at what COST?**, McSherry, Isard, Murray (HotOS 2015).
  Many "scalable" systems need hundreds of cores to beat one well-written
  thread. The best argument for scaling up before scaling out.
  [PDF](https://cs.ubc.ca/~andy/538w-2016/papers/hotos15-paper-mcsherry.pdf)
  · [The Morning Paper summary](https://blog.acolyer.org/2015/06/05/scalability-but-at-what-cost/)
- 📄 **Calvin: Fast Distributed Transactions for Partitioned Database Systems**,
  Thomson, Abadi et al. (SIGMOD 2012). Agree on the order of transactions
  first, then execute deterministically, with no two-phase commit.
  [PDF](https://www.cs.princeton.edu/courses/archive/fall19/cos418/papers/calvin.pdf)
  · [The Morning Paper summary](https://blog.acolyer.org/2019/03/29/calvin-fast-distributed-transactions-for-partitioned-database-systems/)

## 8. Scaling out: Spanner, FoundationDB, Durable Objects

- 📄 **Spanner: Google's Globally-Distributed Database** (OSDI 2012). Paxos per
  shard, 2PC across shards, and TrueTime (GPS and atomic clocks with bounded
  uncertainty) for externally consistent transactions worldwide.
  [PDF](https://courses.cs.duke.edu/spring15/cps210/readings/spanner-osdi2012.pdf)
- 📄 **CockroachDB: The Resilient Geo-Distributed SQL Database**, Taft et al.
  (SIGMOD 2020). Spanner's design without atomic clocks: hybrid logical clocks,
  Raft, serializable by default, with clock uncertainty paid for in restarts.
  [PDF](https://rcs.uwaterloo.ca/~ali/cs854-f23/papers/cockroachdb.pdf)
- 📄 **FoundationDB: A Distributed Unbundled Transactional Key Value Store**,
  Zhou et al. (SIGMOD 2021). A tiny strictly serializable core (optimistic
  concurrency, 5-second transaction limit) with every data model built as a layer
  on top, plus deterministic simulation testing.
  [PDF](https://www.foundationdb.org/files/fdb-paper.pdf)
- 📄 **FoundationDB Record Layer**, Chrysafis et al. (SIGMOD 2019). Apple's
  structured-record layer on FDB: indexes are updated in the *same transaction*
  as the record, and CloudKit runs *billions* of small per-tenant databases on
  it. Scaling by many tiny databases instead of one huge one.
  [arXiv](https://arxiv.org/pdf/1901.04452)
- 📄 **Durable Objects**, Cloudflare. Single-threaded objects with their own
  strongly consistent storage, each globally addressable by name, scaling to
  millions of objects. Entity-per-object scaling, close to "ontology objects as
  the unit of scale."
  [What are Durable Objects?](https://developers.cloudflare.com/durable-objects/concepts/what-are-durable-objects/)
  · [Zero-latency SQLite storage in every Durable Object](https://blog.cloudflare.com/sqlite-in-durable-objects)
  (Kenton Varda, 2024: storage in the same thread as the code, so N+1 queries
  stop being a problem)

## 9. Invariants, not isolation levels

- 📄 **Coordination Avoidance in Database Systems**, Bailis, Fekete, Franklin,
  Ghodsi, Hellerstein, Stoica (VLDB 2015). **Key paper.** Serializability
  protects every invariant without knowing any of them, so it coordinates on every
  conflict. *Invariant confluence* asks a sharper question: can these operations,
  run concurrently, ever break one of the app's *actual* rules? Most of TPC-C
  turns out to need no coordination. If kiln knows the invariants and every
  action, it can make this analysis at compile time.
  [PDF (extended, arXiv)](https://arxiv.org/abs/1402.2237)
  · [VLDB camera-ready](https://sites.cs.ucsb.edu/~rich/class/cs293b-cloud/papers/bailis-avoidance.pdf)
  · [Bailis's thesis](https://www2.eecs.berkeley.edu/Pubs/TechRpts/2015/EECS-2015-206.html)
- 📄 **Feral Concurrency Control**, Bailis et al. (SIGMOD 2015). A study of 67
  Rails apps: invariants live in application code (`validates_uniqueness_of`),
  invisible to the database and racy under concurrency. The evidence that
  invariants belong where the compiler can see them.
  [PDF](https://amplab.cs.berkeley.edu/wp-content/uploads/2015/06/feral-sigmod2015.pdf)
  · [The Morning Paper summary](https://blog.acolyer.org/2015/09/04/feral-concurrency-control-an-empirical-investigation-of-modern-application-integrity/)
- 📄 **Keeping CALM: When Distributed Consistency Is Easy**, Hellerstein &
  Alvaro (CACM 2020). Programs that only add facts (monotonic programs) need no
  coordination. The Bloom language used this to find, *by analyzing the program*,
  where coordination is needed. The closest precedent for a compiler deciding
  where to coordinate. [CACM](https://cacm.acm.org/magazines/2020/9/246941-keeping-calm/fulltext)
  · [arXiv](https://arxiv.org/abs/1901.01930)

---

# C. How to build it

## 10. Database fundamentals

The pieces kiln has to get right, roughly in the order the spikes will need them.

### 10.1 The whole picture
- 📺 **CMU 15-445/645 Intro to Database Systems**, Andy Pavlo. Full lecture
  series on YouTube with slides and notes: storage, buffer pools, indexes,
  query execution, concurrency control, logging and recovery.
  [Course site](https://15445.courses.cs.cmu.edu/fall2025/)
- 📄 **Architecture of a Database System**, Hellerstein, Stonebraker, Hamilton
  (2007). How a real DBMS is put together, including the parts textbooks skip.
  [PDF](https://cs.dartmouth.edu/~cs61/Resources/Papers/fntdb07-architecture.pdf)
- 📄 **Designing Data-Intensive Applications, 2nd edition**, Kleppmann &
  Riccomini (O'Reilly, 2026). The standard map of storage engines, replication,
  partitioning, transactions and consistency.
  [O'Reilly](https://www.oreilly.com/library/view/designing-data-intensive-applications/9781098119058/)

### 10.2 Build one to understand one
- 📄 **Let's Build a Simple Database**, Connor Stack. A SQLite clone in C, step
  by step: pages, a B-tree, a REPL. [Tutorial](https://cstack.github.io/db_tutorial/)
- 📄 **Build Your Own Database From Scratch**, James Smith. A ~3,000-line
  database built up from a key-value store to B-trees, tables, indexes and
  concurrent transactions. The first half is free online.
  [Book](https://build-your-own.org/database/00a_overview)

### 10.3 Storage layouts: rows and columns
- 📄 **The Design and Implementation of Modern Column-Oriented Database
  Systems**, Abadi, Boncz, Harizopoulos, Idreos, Madden (2013). Compression,
  late materialization, vectorized processing: everything that makes column
  stores fast. [PDF](https://ir.cwi.nl/pub/21772/1900000024-Abadi-Vol5-DBS-024.pdf)

### 10.4 Query execution: compiled vs vectorized
- 📄 **Everything You Always Wanted to Know About Compiled and Vectorized
  Queries But Were Afraid to Ask**, Kersten, Leis, Kemper, Neumann, Pavlo,
  Boncz (VLDB 2018). The two main ways to execute queries fast, implemented in
  one system and compared head to head. Directly relevant to how kiln's compiled
  access code should look. [PDF](https://ir.cwi.nl/pub/28470/28470.pdf)
- 📺 **CMU 15-721 Advanced Database Systems**, Andy Pavlo. In-memory engines,
  query compilation, vectorization, modern OLAP.
  [Spring 2024 course site](https://15721.courses.cs.cmu.edu/spring2024/)

### 10.5 Vector search
- 📄 **HNSW**, Malkov & Yashunin (2016, TPAMI 2020). The graph index behind
  most vector databases. [arXiv](https://arxiv.org/abs/1603.09320)
- 📄 **The Faiss Library**, Douze et al. (2024). The design space of vector
  search: quantization, IVF, graph indexes, and their trade-offs.
  [arXiv](https://arxiv.org/abs/2401.08281)
- 📄 **Survey of Vector Database Management Systems**, Pan, Wang, Li (VLDB
  Journal 2024). Names *hybrid queries combining attributes and vectors* as one
  of five core open problems, which is kiln's rows-plus-vectors pitch.
  [arXiv](https://arxiv.org/abs/2310.14021)

### 10.6 Consistency and consensus
- 📄 **Jepsen: Consistency Models.** A clickable map of isolation and
  consistency levels, from read uncommitted to strict serializability, and
  which ones can stay available during a network partition.
  [jepsen.io/consistency](https://jepsen.io/consistency)
- 📄 **In Search of an Understandable Consensus Algorithm (Raft)**, Ongaro &
  Ousterhout (USENIX ATC 2014). Replicated logs, the building block under
  CockroachDB and most modern distributed databases.
  [Paper page](https://www.usenix.org/conference/atc14/technical-sessions/presentation/ongaro)
