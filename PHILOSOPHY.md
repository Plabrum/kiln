# kiln — Philosophy

> Draft. Kiln is a learning project; this document says what we believe and why,
> not what we have built. Open problems live in [QUESTIONS.md](QUESTIONS.md).

## The one-line version

**Storage is a compilation target.** You write what your application needs from
its data. Kiln compiles that into the best physical form for the storage it runs
on: rows, columns, or a vector index. No SQL strings or key-value lookups stand in
between, and no separate database server.

## 1. The database is not a separate server

Most backends look like this: a web server that owns no data, talking over a
network to one or more database servers that own all of it. Every request pays
for that boundary:

- a network hop, often several;
- serialization out of the app's types and back again;
- a query language (SQL) that the compiler treats as an opaque string;
- an ORM or mapping layer that tries to hide all of the above, and leaks.

None of this is required by the problem. It is required by the *architecture*.
SQLite and DuckDB already show that a database can be a library living inside the
process. Kiln goes one step further: the database is not just *in* the
application, it is *compiled with* the application. The query and the code that
uses its results are the same program, visible to the same compiler.

## 2. Specialized stores are an artifact of how infrastructure is sold

A typical stack today:

| Need | Store | Cost |
|------|-------|------|
| transactions | Postgres | the source of truth |
| cache | Redis | a second copy, invalidation bugs |
| analytics | ClickHouse | ETL/CDC pipeline, lag |
| similarity search | a vector DB | another copy, another sync |

Each store exists because its *physical layout* suits one access pattern: row-major
for transactions, columnar for scans, graph or tree indexes for vectors, in-memory
hash tables for hot keys. But the *data* is mostly the same. We copy it between
systems and pay for replication, consistency gaps and operations work, because:

- infrastructure must serve *any* web framework in *any* language, so the store
  can assume nothing about the code using it;
- cloud vendors sell and bill each store as a separate managed product;
- team boundaries harden into system boundaries.

**Kiln flips the deal.** Suppose you *must* use one framework, one language and
one deployment model, and you commit to that fully. What do you get back?

- **Whole-program knowledge.** The compiler sees every query the app can ever
  run. It knows which fields are scanned in bulk, which are fetched by key, and
  which are searched by similarity.
- **One logical dataset, many physical forms.** The same table can be kept
  row-major *and* columnar *and* vector-indexed, because kiln knows which
  queries need which form. Keeping the forms in sync is the database's job, done in
  the same process. There is no pipeline to build.
- **No impedance mismatch.** Your structs are the schema. Your functions are the
  queries. Types are checked end to end, and there is no ORM.
- **Optimizations an external DB can't make.** N+1 loops become visible and can
  be batched. Results flow straight into application code without being
  copied into a wire format.
- **One artifact.** Deploying the app deploys the database logic. Tests run against
  the real engine, not a mock.

The price is real: lock-in to one language and framework, no generic SQL client,
and a harder story for ad-hoc analysis. Kiln accepts that price on purpose.
Generality is what forced the split in the first place.

## 3. Why compilation: the MLIR argument

LLVM IR made it possible to compile many languages for many CPUs. But it is
*low level*. By the time a matrix multiply reaches LLVM IR, it is a pile of
scalar loads, multiplies and branches. Its meaning ("this is a matmul") is gone,
so the compiler cannot hand it to a GPU or TPU that would do it better. MLIR
was built to fix this. It keeps high-level operations as **dialects**, and
**lowers them progressively**, so that at each level the compiler still knows
enough to pick the right hardware.

Application code talking to Postgres has the same problem. Today you have two
choices, and both are bad:

- **Write "good" code.** Squeeze everything you want into a single SQL query, so
  the Postgres optimizer gets to see it. That means learning the dark arts:
  guessing what the planner will do, reading `EXPLAIN` output, and bending your
  logic into the shapes it handles well. The app ends up written for the
  optimizer, not for the problem.
- **Write "bad" code.** Make a hundred lazy queries and stitch the results
  together with business logic: loops, filters, and a lookup dict built after a
  query (which should be illegal). It's easy to write and impossible to optimize,
  because the database only ever sees the fragments.

The split between the two is the real problem. The query lives on one side of a
wire and the logic on the other, so no single optimizer sees the whole thing.
Either the app becomes storage-aware, or the storage sees nothing useful. And once
the app has committed to a physical plan, nothing can retarget it: if an
operation would run better on a column store, you rewrite it by hand against a
different system.

In kiln that choice disappears. The query and the logic around it are one
program, seen by one compiler, so the plain, obvious code *is* the query.

In kiln, storage layouts are treated like hardware targets:

| Hardware world | kiln |
|----------------|------|
| CPU, GPU, TPU | row store, column store, vector index, hot cache |
| high-level dialect | the app's data-access code |
| progressive lowering | logical access → physical plan → kernels over pages |
| kernel launch | running access code over a block of storage |

Application code says *what* it needs. Kiln decides *where and how* it runs, the
way Mojo decides how to run a kernel on a CPU or a GPU.

## 4. Principles

1. **Library, not server.** Kiln runs inside the application process.
2. **Queries are code.** Not SQL, not key-value. Data access is written in Mojo
   and compiled with the app.
3. **Storage is a target.** Physical layouts are backends the compiler lowers to,
   chosen per access pattern.
4. **One truth, many forms.** One logical dataset can have several physical
   representations, kept consistent by kiln, never by a pipeline.
5. **Commit to gain freedom.** We give up generality on purpose, and every
   feature should cash in what that commitment buys.
6. **Vectors are first class.** Similarity is an access pattern like any other,
   not a plugin. Rows and vectors live together and are queried together.
7. **Model the world, not the data.** Types describe real things, the links
   between them, and the actions that change them: an ontology, in Palantir's
   sense. Tables, columns and indexes are how kiln stores that model, not what
   the programmer designs.
8. **The programmer can always override.** Automatic choices must be visible and
   replaceable.

## 5. Non-goals

- SQL compatibility, or being usable from other languages.
- Being a general-purpose database for arbitrary stacks.
- Production readiness. This is a learning project; spikes come before
  architecture, and a spike that disproves an idea is a good outcome.
