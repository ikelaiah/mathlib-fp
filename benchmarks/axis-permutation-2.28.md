# Axis permutation in 2.28.0

## Reproduce

From the repository root with FPC 3.2.2, Python and NumPy 2.3.5, run
`python3 benchmarks/check_axis_permutation.py`. Use `--compiler PATH`
for another target compiler. The [driver](check_axis_permutation.py)
compiles the [Pascal probe](AxisPermutationProbe.lpr) twice, with range,
overflow, I/O, assertion and heap checks and with `-O3`. To check
test sensitivity separately run `python3 tools/check_axis_permutation_mutations.py`.

## Feasibility

A dictionary keyed by coordinates and NumPy transpose on unsigned
64-bit words agree on 6,565 combinations of ranks 0–4, extents 0–3
and all permutations. Three more cases include an asymmetric cycle,
rank five and rank 32. Both builds of the prototype matched all
34,819 words, including signed zeros and NaN payloads. The probe
also checks inverse and composition identities and 11 invalid orders.
Reversing the mapping or using the wrong input stride broke the
checks. [Example 64](../examples/64_reorder_trials.pas) recovers the
mean of 17 from the reordered readings. Reshaping alone gives 4.75.

In the first Linux run the 8 MiB reversal took a median 32.13 ms
with direct copying, 27.03 ms with adjacent swaps and 50.95 ms with
a public gather. We chose direct copying for its bounded storage.
It used one payload plus 320 bytes. Swapping adjacent axes repeatedly
and gathering through `ValueAt` followed by `FromValues` both needed
two payloads at peak. See the [contract](../tasks/spec-2.28.md).

## Engineering checks

For [8,S,16] use S = 1,024 or 8,192 for 1 or 8 MiB of Double data.
Orders 012, 102 and 210 mean identity, swap the first two axes and
reverse all axes. For the reversal, OneTrial builds just one S × 8
matrix. NativeMean reduces axis 1 in the original layout. Those
two alternatives answer smaller questions.

Prepare the input and reference before measurement. Instrument one
call separately using the Pascal heap manager. Check the output
outside timing. Rotate method order over five batches of 8 or 1
calls respectively. The tables report extra peak heap bytes, allocation
calls and elapsed milliseconds per operation as median and range.
The direct path at rank three must stay within five allocations and
1,024 bytes beyond the output payload (no payload for identity).
These are workload observations. Shared runner load and memory locality
affect timings. The measurements do not establish a portable speed ratio.

### Linux x86-64 on AMD EPYC 9V74

| S | Order | Method | Bytes | Calls | Median ms | Min–max ms |
| ---: | --- | --- | ---: | ---: | ---: | ---: |
| 1024 | 012 | Direct | 192 | 3 | 0.0010 | 0.0006–0.0012 |
| 1024 | 012 | Swaps | 128 | 2 | 0.0006 | 0.0005–0.0008 |
| 1024 | 012 | PublicGather | 2097536 | 6 | 10.2347 | 6.4188–18.8070 |
| 1024 | 102 | Direct | 1048896 | 5 | 0.9886 | 0.8378–1.9066 |
| 1024 | 102 | Swaps | 1049024 | 7 | 1.0807 | 0.8730–2.5789 |
| 1024 | 102 | PublicGather | 2097536 | 6 | 6.0727 | 5.1753–14.1720 |
| 1024 | 210 | Direct | 1048896 | 5 | 3.0761 | 1.8635–3.5466 |
| 1024 | 210 | Swaps | 2097728 | 17 | 5.4015 | 4.0395–10.1062 |
| 1024 | 210 | PublicGather | 2097536 | 6 | 11.2320 | 6.2431–16.0025 |
| 1024 | 210 | OneTrial | 65760 | 3 | 0.3605 | 0.2204–0.6162 |
| 1024 | 210 | NativeMean | 1152 | 3 | 3.1757 | 2.2514–5.8697 |
| 8192 | 012 | Direct | 192 | 3 | 0.0044 | 0.0039–0.0057 |
| 8192 | 012 | Swaps | 128 | 2 | 0.0034 | 0.0029–0.0048 |
| 8192 | 012 | PublicGather | 16777600 | 6 | 41.5150 | 39.6602–48.4976 |
| 8192 | 102 | Direct | 8388928 | 5 | 5.9042 | 5.5046–7.7056 |
| 8192 | 102 | Swaps | 8389056 | 7 | 7.0665 | 4.9744–7.8124 |
| 8192 | 102 | PublicGather | 16777600 | 6 | 34.5773 | 31.9024–36.7562 |
| 8192 | 210 | Direct | 8388928 | 5 | 29.4440 | 22.5692–31.1464 |
| 8192 | 210 | Swaps | 16777792 | 17 | 29.1177 | 25.2351–31.6479 |
| 8192 | 210 | PublicGather | 16777600 | 6 | 62.5987 | 38.6455–75.8724 |
| 8192 | 210 | OneTrial | 524512 | 3 | 3.3673 | 1.8515–3.6700 |
| 8192 | 210 | NativeMean | 1152 | 3 | 17.8704 | 10.5100–19.5984 |

### Win64 on GitHub windows-latest

| S | Order | Method | Bytes | Calls | Median ms | Min–max ms |
| ---: | --- | --- | ---: | ---: | ---: | ---: |
| 1024 | 012 | Direct | 192 | 3 | 0.0003 | 0.0003–0.0004 |
| 1024 | 012 | Swaps | 128 | 2 | 0.0003 | 0.0003–0.0003 |
| 1024 | 012 | PublicGather | 2097536 | 6 | 2.3240 | 2.3138–2.3362 |
| 1024 | 102 | Direct | 1048896 | 5 | 0.2720 | 0.2693–0.2740 |
| 1024 | 102 | Swaps | 1049024 | 7 | 0.2710 | 0.2671–0.2740 |
| 1024 | 102 | PublicGather | 2097536 | 6 | 2.3128 | 2.3083–2.3252 |
| 1024 | 210 | Direct | 1048896 | 5 | 0.6128 | 0.5985–0.9378 |
| 1024 | 210 | Swaps | 2097728 | 17 | 1.4384 | 1.4017–1.4509 |
| 1024 | 210 | PublicGather | 2097536 | 6 | 2.3812 | 2.3587–2.5553 |
| 1024 | 210 | OneTrial | 65760 | 3 | 0.1182 | 0.1147–0.1238 |
| 1024 | 210 | NativeMean | 1152 | 3 | 1.0546 | 1.0497–1.0612 |
| 8192 | 012 | Direct | 192 | 3 | 0.0010 | 0.0008–0.0011 |
| 8192 | 012 | Swaps | 128 | 2 | 0.0009 | 0.0007–0.0011 |
| 8192 | 012 | PublicGather | 16777600 | 6 | 18.1872 | 18.0789–18.8491 |
| 8192 | 102 | Direct | 8388928 | 5 | 1.9230 | 1.8867–1.9368 |
| 8192 | 102 | Swaps | 8389056 | 7 | 1.9178 | 1.9024–1.9375 |
| 8192 | 102 | PublicGather | 16777600 | 6 | 18.1327 | 18.0932–20.6836 |
| 8192 | 210 | Direct | 8388928 | 5 | 5.4839 | 5.4450–6.0161 |
| 8192 | 210 | Swaps | 16777792 | 17 | 10.8881 | 10.8256–11.0224 |
| 8192 | 210 | PublicGather | 16777600 | 6 | 18.9172 | 18.7930–18.9598 |
| 8192 | 210 | OneTrial | 524512 | 3 | 1.0615 | 1.0597–1.1664 |
| 8192 | 210 | NativeMean | 1152 | 3 | 8.5392 | 8.5074–9.0580 |

### Win32 on GitHub windows-latest

| S | Order | Method | Bytes | Calls | Median ms | Min–max ms |
| ---: | --- | --- | ---: | ---: | ---: | ---: |
| 1024 | 012 | Direct | 96 | 3 | 0.0006 | 0.0003–0.0006 |
| 1024 | 012 | Swaps | 64 | 2 | 0.0003 | 0.0002–0.0006 |
| 1024 | 012 | PublicGather | 2097344 | 6 | 2.9116 | 2.9008–3.6559 |
| 1024 | 102 | Direct | 1048736 | 5 | 0.2815 | 0.2807–0.3440 |
| 1024 | 102 | Swaps | 1048800 | 7 | 0.2814 | 0.2797–0.2819 |
| 1024 | 102 | PublicGather | 2097344 | 6 | 2.8889 | 2.8841–2.9061 |
| 1024 | 210 | Direct | 1048736 | 5 | 0.7434 | 0.7324–0.7632 |
| 1024 | 210 | Swaps | 2097440 | 17 | 1.6369 | 1.6242–1.6582 |
| 1024 | 210 | PublicGather | 2097344 | 6 | 2.9078 | 2.8936–2.9569 |
| 1024 | 210 | OneTrial | 65680 | 3 | 0.1381 | 0.1357–0.1588 |
| 1024 | 210 | NativeMean | 1088 | 3 | 3.6998 | 3.6979–3.7016 |
| 8192 | 012 | Direct | 96 | 3 | 0.0009 | 0.0009–0.0010 |
| 8192 | 012 | Swaps | 64 | 2 | 0.0007 | 0.0007–0.0012 |
| 8192 | 012 | PublicGather | 16777408 | 6 | 22.7755 | 22.6920–22.9799 |
| 8192 | 102 | Direct | 8388768 | 5 | 2.0821 | 2.0553–2.1327 |
| 8192 | 102 | Swaps | 8388832 | 7 | 2.0776 | 2.0479–2.0902 |
| 8192 | 102 | PublicGather | 16777408 | 6 | 22.7834 | 22.7315–30.3094 |
| 8192 | 210 | Direct | 8388768 | 5 | 6.6513 | 6.0507–7.1906 |
| 8192 | 210 | Swaps | 16777504 | 17 | 13.3219 | 13.0922–16.5311 |
| 8192 | 210 | PublicGather | 16777408 | 6 | 23.5525 | 23.3970–23.6774 |
| 8192 | 210 | OneTrial | 524432 | 3 | 1.2420 | 1.2131–2.1280 |
| 8192 | 210 | NativeMean | 1088 | 3 | 29.5884 | 29.5262–29.6328 |

## Results

The integrated operation matched the references in both builds on
Linux x86-64, Win64 and Win32. Each checked probe reported zero
unfreed blocks. The targeted tests caught all eight injected faults
on each platform. The [Windows run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52936721171)
also ran the trial example through clean Lazarus 4.8 package links
on both targets.

The direct 8 MiB reversal required five allocations on each platform.
Overhead was 320 bytes on both 64-bit targets and 160 on Win32.
Keeping the last axis contiguous helped on these inputs. For just one
trial, a direct matrix fill used about 512 KiB. For a single mean over
samples, reducing the original array avoided moving the readings.
