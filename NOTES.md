# kiln (working name)

A combined **vector store + row store** database written in Mojo. This is a learning project, built through a series of spikes before any architecture is fixed.

## Core principle (to discuss further)

- **Not SQL, not key-value.** Users write specialized data-access code that is *compiled into queries*.
- Mojo lets code be compiled for different target devices (CPU, GPU). The idea is a **storage target**: data-access code is lowered and specialized for where and how the data lives, the way a kernel is compiled for a GPU.
- Open questions:
  - What does user-written access code look like?
  - What can Mojo do at compile time: `comptime`, parameters, traits, MLIR?
  - Where would a custom target hook in?
  - What gets specialized: schema, layout, index choice, filter predicates?

## Undecided

- Embedded library vs. server (probably embedded to start).
- Persistence model.

## Spike plan (proposed, reorder freely)

| # | Spike | Learn |
|---|-------|-------|
| 00 | Toolchain + SIMD dot product | Mojo setup, current API (done) |
| 01 | Vector kernels + brute-force top-k | dot/L2/cosine, heap top-k, compare to numpy |
| 02 | Row layout | fixed schema, row-major vs columnar, scan + filter speed |
| 03 | Hybrid query | filtered vector search: pre-filter vs post-filter |
| 04 | **Compile-time specialization / "storage target"** | how far comptime + parameters go in specializing user access code; whether Mojo exposes target/MLIR hooks |
| 05 | ANN index | HNSW or IVF, recall vs speed |
| 06 | Persistence | mmap'd file, snapshot, then WAL? |

## Environment findings

- **Mojo nightly** (1.4.0.dev2026121305 as of 2026-12-13), installed through uv from Modular's nightly index. See CLAUDE.md for how to upgrade.
- Machine: i5-6600T (4 cores, AVX2 + FMA, no AVX-512), 16 GB RAM. `simd_width_of[float32]` = 8.
- Spike 00: a 768-dim f32 dot product takes ~85–88 ns (~18 GFLOP/s on one core), the same on 1.2.0 and on nightly.
