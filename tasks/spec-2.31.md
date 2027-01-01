# Real vector mathematics for 2.31

**Implementation contract.** The [Phase 1 study](../benchmarks/vector-2.31.md)
identified validation as a large part of channel calibration time. The
[implementation](../src/AlgebraLib.VectorKernels.pas) adds checked
elementwise transforms to `TVectorKit` and optimizes real `AxpyInto`.
[Example 66](../examples/66_vector_transforms.pas) converts three calibrated
readings to log power and RMS voltage. It retains the previous report when
a new reading is zero. The published 2.30 API snapshot stays frozen.

## Public interface

Import `AlgebraLib.VectorKernels` directly or use the aliases exported by
`AlgebraLib.Vectors`. These are static methods on the existing class.

```pascal
class function Sin(const X: TRealVector): TRealVector; static;
class procedure SinInto(const X: TRealVector; var Destination: TRealVector); static;
class function Exp(const X: TRealVector): TRealVector; static;
class procedure ExpInto(const X: TRealVector; var Destination: TRealVector); static;
class function Ln(const X: TRealVector): TRealVector; static;
class procedure LnInto(const X: TRealVector; var Destination: TRealVector); static;
class function Sqrt(const X: TRealVector): TRealVector; static;
class procedure SqrtInto(const X: TRealVector; var Destination: TRealVector); static;
```

Each operation maps contiguous binary64 elements in zero-based index order.
Empty input yields empty output. A nonempty allocating result owns independent
storage. A correctly sized destination requires no steady-state allocation.
Exact in-place use and a second variable sharing the same buffer are allowed.
All aliases see writes to a reused buffer. A resize leaves other aliases to
the original destination unchanged. Time is linear in the vector length.
Prepared calls use constant extra space.

All four operations reject nonfinite inputs with `EVectorError`. Validate
the entire input before resizing or writing, including the final element.
On rejection preserve the destination's length, storage and contents.

| Method | Domain and special cases |
| --- | --- |
| `Sin` | Radians with magnitude at most 65,536, inclusive. Preserve signed zero. Reduce by the nearest multiple of π using four pieces before calling scalar sine. |
| `Exp` | At most 709.78271289338397, the last binary64 value below ln(MaxDouble). Reject the next larger value. Permit gradual underflow and rounding to zero. |
| `Ln` | Strictly positive, including subnormals. Reject either signed zero. |
| `Sqrt` | Nonnegative. Preserve signed zero. |

For nonempty calls, require round-to-nearest and masked denormal, underflow
and precision exceptions. Reject unsupported settings with `EVectorError`
before touching the destination. The operations leave the caller's rounding
mode and exception masks unchanged. Ordinary arithmetic may set sticky flags.
The numerical checks assume the standard FPC environment with gradual
underflow. They do not qualify flush-to-zero or reduced x87 precision.

## Compatibility and implementation

The API preview adds exactly eight declarations. All 3,488 previous
declarations and classifications remain. The new names shadow unqualified
scalar intrinsics in descendants and `with TVectorKit do` scopes. Use
`System.Sin`, `System.Exp`, `System.Ln` and `System.Sqrt` there. Both
existing `Norm2` overloads now qualify their scalar square roots.

Only real `AxpyInto` and its allocating wrapper use the faster paired
validation. On Linux x86-64 and Win64 skip pairs of ordinary finite values
and zeros. At the first subnormal or nonfinite input, resume the RTL checks
for the remaining X suffix, then the remaining Y suffix. This avoids
rescanning a long valid prefix while preserving length, X, Y, scalar error
priority. Other targets use the two original RTL scans, including Win32.
The arithmetic loop and the complex overloads retain their prior behavior.

## Integration checks

Run the [unit tests](../tests/TestVectorTransforms.pas) through
`tests/TestRunner.lpr`. The [study driver](../benchmarks/vector_study.py)
checks both allocating and reusable results, sizes 0, 1, 3, 1,023, 1,024,
65,536 and 1,048,576, storage reuse, aliasing, error precedence and late
failure. It uses independent 90-digit mpmath 1.3.0 references (BSD licence,
test-only). The 5,866 numerical cases require scaled error
`abs(error)/max(1,abs(reference))` at most 2e-12. Tiny normal results below
1e-12 also require relative error at most 2e-12. Allow one spacing for
subnormals and zero, with explicit sign checks for sine and square root.

```sh
python3 benchmarks/vector_study.py --checks-only
python3 benchmarks/vector_study.py > ordinary.json
python3 benchmarks/vector_study.py --late-subnormal > late.json
```

Use `--compiler PATH` to select an FPC installation. Time the two 64-bit
targets, and check Win32 without timing. Require median calibration speedup
of at least 1.2× at both large sizes, measured over three fresh processes.
Investigate repeatable regressions above 5%. The control reproduces the
2.30 validation loops in the same executable. The report compares control
and integrated calibration followed by the same new `LnInto`.

### Phase 2 results

[Raw timings](../benchmarks/vector-integrated-2.31.csv) contain six
alternating batches in ns per element for each method and process. Divide
the control batch median by the integrated batch median for each process,
then take the median of the three ratios. For calibration use `current` and
`resumed`. For the full report use `reuse_report` and `fast_report`.
The late case puts the smallest positive subnormal at the end of Y.

| Host | Elements | Calibration | Calibration, late subnormal | Full report |
| --- | ---: | ---: | ---: | ---: |
| Linux x86-64 | 1,024 | 4.05× | 4.44× | 1.41× |
| Linux x86-64 | 65,536 | 4.21× | 4.75× | 1.40× |
| Linux x86-64 | 1,048,576 | 3.34× | 4.07× | 1.34× |
| Win64 | 1,024 | 3.96× | 3.93× | 1.23× |
| Win64 | 65,536 | 4.01× | 4.02× | 1.24× |
| Win64 | 1,048,576 | 3.93× | 3.99× | 1.25× |

These single-worker measurements used FPC 3.2.2 with `-B -FcUTF8 -O3`
on AMD EPYC 9V74 (Linux) and AMD64 family 25 model 1 (Windows Server 2025).
Shared hosts had uncontrolled clocks and affinity. Prepared operations
allocated no memory on the measured inputs. The timings are specific to
these Pascal implementations and hosts. They provide no comparison with
MtxVec.

All 1,233 tests passed on Linux (normal, checked, optimized and heap-traced)
and on [Win64 and Win32](https://github.com/ikelaiah/mathlib-fp/actions/runs/53110849476).
The Linux heap trace reported zero unfreed blocks. Both numerical profiles
passed on all three targets. The [Windows artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/53111656160)
verified the archive digest, numerical checks, allocation counts and timings.
A supplemental optimized Linux sweep tested the nearest binary64 value
to each kπ for k = 1 through 20,860, both adjacent values and both signs.
All 125,160 sine inputs passed the same 90-digit comparison.

## Engineering evidence

Run `python3 benchmarks/vector_study.py --checks-only --dense` for
142,372 cases per profile. Use `--subnormal early`, `--subnormal middle`
and `--subnormal late` separately to place one subnormal at the start,
midpoint or end of Y. See the [reference procedure](../docs/releases/2.31.0/numerical-evidence-provenance.md)
and [release checks](../docs/releases/2.31.0/qualification.md).

### Subnormal input on Linux x86-64

| Elements | First | Middle | Last | First, longer repeat |
| --- | ---: | ---: | ---: | ---: |
| 1,024 | 0.935× | 1.652× | 4.114× | 1.043× |
| 65,536 | 1.010× | 1.725× | 4.147× | 1.093× |
| 1,048,576 | 0.970× | 1.744× | 3.743× | 0.991× |

The first short run at 1,024 tripped the 5% investigation threshold.
To isolate it, compile the 2.30.0 vector unit under a different unit
name alongside the integrated code. Time only the two real `AxpyInto`
methods, raising the warm-up batch target from 1/12 to 1/4 second.
Across nine fresh processes, six alternating batches each, the median
slowdown did not recur. At the largest size the first three ratios were
0.816, 1.002 and 0.919, and the full set ranged from 0.816 to 1.325.
Expect little benefit when the first pair forces the RTL fallback.

### Subnormal input on Win64

The [Windows run](https://github.com/ikelaiah/mathlib-fp/actions/runs/53112337961)
used the same three-process comparison. The first position left little
room for improvement. At the midpoint roughly half the validation work
could use the paired checks.

| Elements | First | Middle | Last |
| --- | ---: | ---: | ---: |
| 1,024 | 1.000× | 1.609× | 4.162× |
| 65,536 | 1.003× | 1.614× | 4.191× |
| 1,048,576 | 1.003× | 1.613× | 4.146× |

Single precision, complex functions, strided storage, expression fusion and
new instruction-set requirements remain outside this change.
