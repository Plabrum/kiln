# Spike 01: one truth, two forms.
#
# The same products (a price plus a 64-dim embedding) are stored two ways:
#   RowTable:    [price, e0..e63][price, e0..e63]...   (row-major)
#   ColumnTable: [price, price, ...] + [e0..e63, e0..e63, ...]   (columnar)
#
# Each query is written ONCE, generic over the `Table` trait, and the compiler
# specializes it for each layout: storage as a compilation target, in miniature.
#
# Question: same answers on both layouts? And how much does layout matter for
# a pure scan versus a hybrid filter + vector search?
#
# Run: uv run mojo run spikes/01_two_layouts/main.mojo

from std.random import seed, random_float64
from std.sys import simd_width_of
from std.time import perf_counter_ns

comptime N = 200_000  # products
comptime DIM = 64  # embedding dimensions
comptime K = 5  # top-k
comptime W = simd_width_of[DType.float32]()


# ---------------------------------------------------------------- the trait --


trait Table:
    def size(self) -> Int:
        ...

    def price(self, i: Int) -> Float32:
        ...

    def similarity(self, i: Int, q: List[Float32]) -> Float32:
        ...


# -------------------------------------------------------------- the layouts --


struct RowTable(Movable, Table):
    comptime STRIDE = 1 + DIM  # price, then the embedding
    var data: List[Float32]

    def __init__(out self, prices: List[Float32], embs: List[Float32]):
        self.data = List[Float32](length=N * Self.STRIDE, fill=0)
        for i in range(N):
            self.data[i * Self.STRIDE] = prices[i]
            for k in range(DIM):
                self.data[i * Self.STRIDE + 1 + k] = embs[i * DIM + k]

    def size(self) -> Int:
        return N

    def price(self, i: Int) -> Float32:
        return self.data[i * Self.STRIDE]

    def similarity(self, i: Int, q: List[Float32]) -> Float32:
        var row = self.data.unsafe_ptr().unsafe_offset(i * Self.STRIDE + 1)
        return dot(row, q)


struct ColumnTable(Movable, Table):
    var prices: List[Float32]
    var embs: List[Float32]

    def __init__(out self, var prices: List[Float32], var embs: List[Float32]):
        self.prices = prices^
        self.embs = embs^

    def size(self) -> Int:
        return N

    def price(self, i: Int) -> Float32:
        return self.prices[i]

    def similarity(self, i: Int, q: List[Float32]) -> Float32:
        var row = self.embs.unsafe_ptr().unsafe_offset(i * DIM)
        return dot(row, q)


def dot(v: ImmPointer[Float32, _], q: List[Float32]) -> Float32:
    var qp = q.unsafe_ptr()
    var acc = SIMD[DType.float32, W](0)
    comptime for k in range(0, DIM, W):
        acc += v.unsafe_load[width=W](k) * qp.unsafe_load[width=W](k)
    return acc.reduce_add()


# -------------------------------------------- queries: written once, generic --


def avg_price[T: Table](t: T) -> Float32:
    """Analytic scan: touches one field of every row."""
    var total: Float32 = 0
    for i in range(t.size()):
        total += t.price(i)
    return total / Float32(t.size())


def cheap_and_similar[T: Table](
    t: T, q: List[Float32], max_price: Float32
) -> List[Int]:
    """Hybrid query: the K most similar products under max_price."""
    var ids = List[Int](length=K, fill=-1)
    var scores = List[Float32](length=K, fill=-1e30)
    for i in range(t.size()):
        if t.price(i) >= max_price:
            continue
        var s = t.similarity(i, q)
        if s <= scores[K - 1]:
            continue
        var j = K - 1  # insertion into the sorted top-k
        while j > 0 and scores[j - 1] < s:
            scores[j] = scores[j - 1]
            ids[j] = ids[j - 1]
            j -= 1
        scores[j] = s
        ids[j] = i
    return ids^


# ------------------------------------------------------------------ harness --


def ms_since(t0: Int) -> Float64:
    return Float64(perf_counter_ns() - t0) / 1e6


def main():
    seed(42)
    var prices = List[Float32](length=N, fill=0)
    var embs = List[Float32](length=N * DIM, fill=0)
    for i in range(N):
        prices[i] = Float32(random_float64(1.0, 100.0))
    for i in range(N * DIM):
        embs[i] = Float32(random_float64(-1.0, 1.0))
    var q = List[Float32](length=DIM, fill=0)
    for k in range(DIM):
        q[k] = Float32(random_float64(-1.0, 1.0))

    var rows = RowTable(prices, embs)
    var cols = ColumnTable(prices^, embs^)

    comptime REPS = 20
    print(N, "products,", DIM, "dims, SIMD width", W, "| best of", REPS, "runs\n")

    # --- analytic scan ---
    var row_avg: Float32 = 0
    var col_avg: Float32 = 0
    var row_ms = 1e9
    var col_ms = 1e9
    for _ in range(REPS):
        var t0 = perf_counter_ns()
        row_avg = avg_price(rows)
        row_ms = min(row_ms, ms_since(t0))
        t0 = perf_counter_ns()
        col_avg = avg_price(cols)
        col_ms = min(col_ms, ms_since(t0))
    print("avg_price          rows:", row_ms, "ms   columns:", col_ms, "ms")
    print("  answers:", row_avg, "vs", col_avg, "| columns", row_ms / col_ms, "x faster")

    # --- hybrid filter + vector search ---
    var row_ids = List[Int]()
    var col_ids = List[Int]()
    row_ms = 1e9
    col_ms = 1e9
    for _ in range(REPS):
        var t0 = perf_counter_ns()
        row_ids = cheap_and_similar(rows, q, 20.0)
        row_ms = min(row_ms, ms_since(t0))
        t0 = perf_counter_ns()
        col_ids = cheap_and_similar(cols, q, 20.0)
        col_ms = min(col_ms, ms_since(t0))
    print("\ncheap_and_similar  rows:", row_ms, "ms   columns:", col_ms, "ms")
    var same = True
    for k in range(K):
        if row_ids[k] != col_ids[k]:
            same = False
    print("  top", K, "ids (rows):", row_ids[0], row_ids[1], row_ids[2], row_ids[3], row_ids[4])
    print("  same answer on both layouts:", same, "| columns", row_ms / col_ms, "x faster")
