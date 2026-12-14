# kiln — Open Questions

> Questions that shape the design. Each one is answered by discussion or by a
> spike. When one is settled, record the answer and how we got it.
> Status: **open** · **spike** (a spike will answer it) · **settled**

## Compilation & the storage target

1. **What does "target" mean, concretely?** — open
   A literal compiler backend? A GPU-style kernel launch over storage blocks?
   Compile-time specialization of generic code to a layout? Probably launch on
   top of specialization, but undecided.
2. **Can we hook into Mojo's compiler at all?** — spike
   Is there any public way to add a target, dialect or compiler pass? If not, how
   far do compile-time parameters, traits and target-conditional code get us?
3. **Can kiln see inside a query?** — spike
   Picking an index needs the query's structure. Can we trace user code with a
   "symbolic row" at compile time, JAX-style, to build a plan? Or must queries
   be written as compile-time combinators?
4. **Who picks the physical plan?** — open
   Automatic optimizer, explicit Halide-style schedule, or a default the user can
   override?
5. **When are queries known?** — open
   Compiling into the binary at build time is natural. Do we ever need ad-hoc
   queries at runtime (debugging, analytics, admin)? What is the escape hatch?
6. **Can a plain struct be the schema?** — spike
   Does Mojo's compile-time reflection let kiln enumerate fields, types and
   offsets, so that it can derive layouts from a struct?

## Data model

7. **One truth, many forms: how are forms kept consistent?**
   — open
   Synchronously on write? Lazily? What does a write cost when a table is both
   row-major and columnar and vector-indexed?
8. **How does kiln decide which forms to keep?** — open
   From the set of compiled queries? From profiles? From hints?
9. **What is a vector, in the type system?** — open
   Fixed dimension as a compile-time parameter? Which element types (f32, f16,
   int8, binary)? Which distance metrics?
9a. **How does the ontology map onto storage?** — open
   Objects map to rows naturally. How are links stored: foreign keys, adjacency
   lists, a graph form as a third storage target? Do link-heavy queries
   ("everything connected to X") need their own physical form?
9b. **Are actions the only way to write?** — open
   Palantir writes through actions, and SpacetimeDB through reducers. If every
   write is a named, compiled action, kiln knows every write path at build
   time. Does that make keeping many forms in sync tractable?

## No database server

10. **Where does the data live when there are many app instances?** — open
    This is the big one. Removing the DB server means the app tier holds the
    state. Sharding? A single writer? Replication between app processes?
11. **What does a deploy mean?** — open
    A new binary may have new queries and therefore want new physical layouts.
    Does deploying trigger a data migration? Can old and new versions run
    together during a rollout?
12. **How do schema changes work?** — open
    If structs are the schema, changing a struct means changing data on disk.
13. **Is kiln also a web framework?** — open
    "You must use *this* framework" implies one. Mojo has no mature web
    framework. Do we build a minimal one, or stay a library for now?

## Storage & durability

14. **What is the persistence model?** — open
    In-memory with snapshots, mmap'd pages, WAL, or an LSM tree?
15. **What are the concurrency and transaction semantics?** — open
    Single writer? MVCC? What does isolation mean when a query is compiled code?
16. **Embedded library or server, at first?** — open
    Leaning embedded; spikes will tell.

## Settled

*(none yet)*
