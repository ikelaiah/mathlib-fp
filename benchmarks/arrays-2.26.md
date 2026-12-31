# Array calibration evidence for 2.26.0

[Example 62](../examples/62_array_calibration.pas) applies channel offsets
and gains to trial × sample × channel readings. The
[contract](../tasks/spec-2.26.md) defines row-major indexing and
trailing-axis broadcasting. See the [guide](../docs/guides/domains/algebra.md#calibrate-multidimensional-arrays)
for the ownership rules and [candidate qualification](../docs/releases/2.26.0/qualification.md) for the archive checks.

## Independent comparison

[check_ndarrays.py](check_ndarrays.py) compiles the
[Pascal probe](NDArrayProbe.lpr) with range and overflow checks. It
enumerates every ordered pair of shapes of ranks zero through three
with extents 0, 1, 2 and 3. The 85 shapes give 7,225 pairs. Three more
pairs cover unequal higher ranks, two-sided expansion and rank 32.

For flat position i, the inputs are ((i mod 23) − 9) divided by 7
and 11 respectively. The reference uses NumPy's `broadcast_shapes` and
elementwise operations, and compares every shape and flattened result.
The metric is |observed − reference| / max(1, |reference|) with a
limit of 1e−12. Empty outputs still require the exact shape.
NumPy 2.3.5 is a development dependency for this comparison only.

| FPC 3.2.2 target | Compatible pairs | Rejected pairs | Values checked | Largest scaled error |
| --- | ---: | ---: | ---: | ---: |
| Linux x86-64 | 2,482 | 4,746 | 28,713 | 5.551e−17 |
| Win64 | 2,482 | 4,746 | 28,713 | 5.551e−17 |
| Win32 | 2,482 | 4,746 | 28,713 | 5.551e−17 |

The [Windows development run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52885308219)
also passed 1,183 tests and Example 62 on each Windows target, all
examples and output checks on Win64, and both Lazarus 4.8 package
builds. It used the library and examples from `845e674`.

## Storage

[NDArrayStorage.lpr](NDArrayStorage.lpr) adds [2,1,3] and [S,1].
It measures the increase in live FPC heap during the call, excluding
input construction and the subsequent check of every element. The Linux
x86-64 run with FPC 3.2.2 and `-O3` gave these measurements.

| Samples S | Result bytes | Peak extra heap bytes | Allocation calls |
| ---: | ---: | ---: | ---: |
| 1,024 | 49,152 | 49,472 | 5 |
| 65,536 | 3,145,728 | 3,146,048 | 5 |
| 262,144 | 12,582,912 | 12,583,232 | 5 |

The measured overhead was 320 bytes at all three lengths. Allocator
overhead varies by platform. A chained subtract and multiply also holds
the intermediate array until the multiply finishes.

## Regression checks

Linux x86-64 passed all 1,183 tests under `-O3` and again with
`-Cr -Co -Ci -Sa -gl -gh`. Heap tracing reported zero unfreed blocks.
All 63 examples ran and 44 output contracts passed. A clean control
passed and all eight [injected faults](../tools/check_ndarray_mutations.py)
were detected by assertions covering exports, coordinate calculation,
slice step, alignment, subtraction order, multiplication, empty axes and
shape compatibility.

Two independent previews of the 2.26.0 API snapshot were byte-identical.
The new unit adds 15 advanced declarations. The 56 existing units and
all 3,448 declarations retained their exact snapshot entries. The
published baseline remains 2.25.0.

## Reproduce from the repository root

```sh
python3 benchmarks/check_ndarrays.py
python3 tools/check_ndarray_mutations.py
mkdir -p build-temp/ndarray-storage
fpc -B -O3 -FcUTF8 -Fusrc -Fubenchmarks -FUbuild-temp/ndarray-storage \
  -FEbuild-temp/ndarray-storage benchmarks/NDArrayStorage.lpr
build-temp/ndarray-storage/NDArrayStorage
```
