from std.sys import simd_width_of
from std.time import perf_counter_ns

comptime W = simd_width_of[DType.float32]()


def dot(a: Span[Float32, _], b: Span[Float32, _]) -> Float32:
    var n = len(a)
    var pa = a.unsafe_ptr()
    var pb = b.unsafe_ptr()
    var acc = SIMD[DType.float32, W](0)
    var i = 0
    while i + W <= n:
        acc += pa.unsafe_load[width=W](i) * pb.unsafe_load[width=W](i)
        i += W
    var s = acc.reduce_add()
    while i < n:
        s += a[i] * b[i]
        i += 1
    return s


def main():
    comptime n = 768
    var a = List[Float32](length=n, fill_with=lambda i: Float32(i % 7) * 0.5)
    var b = List[Float32](length=n, fill_with=lambda i: Float32(i % 3))
    var t0 = perf_counter_ns()
    var r: Float32 = 0
    for _ in range(100_000):
        r += dot(a, b)
    var dt = perf_counter_ns() - t0
    print("simd width:", W, "| result:", r, "| ns/dot:", Float64(dt) / 100_000)
