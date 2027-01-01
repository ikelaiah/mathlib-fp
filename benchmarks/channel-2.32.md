# Reading one interleaved channel

For one pass, try a [channel view](../docs/guides/domains/algebra.md#read-interleaved-channels).
For repeated passes over a wide recording, try gathering once. On Linux,
copying the last of 32 channels once and then running eight sums took
about 35% of the direct time. Direct access used no temporary sample array.

## Reproduce

```sh
python3 benchmarks/channel_study.py --output channel.csv
```

Use `--compiler PATH` to select FPC. The [driver](channel_study.py)
compiles [ChannelStudy](ChannelStudy.lpr) with `-B -FcUTF8 -O3`. It runs
three fresh processes, one worker each. Each report starts with the same
resident array of Double samples, `(i mod 127) - 63` at zero-based index
`i`. The direct path constructs a view of the last channel. The other
allocates a channel, gathers once and constructs a unit-stride view.
Both call the same compensated sum once or eight times. An independent
integer-valued sum checks the report. Input generation is outside timing.

Each process warms up to a 20 ms batch target and alternates order for six
batches per path. Divide ticks by clock frequency and repetitions to obtain
seconds per report. Divide the median gathered time by the median direct
time in each process, then take the median of three ratios. Above one
favors direct access. Compare single and repeated passes separately.
Allocation hooks measure calls and incremental live heap in a separate
report before timing. These shared hosts have uncontrolled clocks and
affinity. No vendor library is measured.

## Linux x86-64

FPC 3.2.2, AMD EPYC 9V74, monotonic clock. The
[raw batches](channel-linux-2.32.csv) include repetitions and peak storage.
Direct reports made zero allocation calls. Gathering used one allocation,
8,256 bytes at 1,024 frames and 2,097,216 bytes at 262,144 frames.

| Channels | 1,024 frames, one pass | 262,144 frames, one pass | 262,144 frames, eight passes |
| ---: | ---: | ---: | ---: |
| 2 | 1.216 | 2.299 | 1.171 |
| 8 | 1.181 | 2.756 | 1.091 |
| 32 | 1.174 | 1.087 | 0.353 |

The wide repeated case favors copying in all three processes. A stride of
32 doubles spaces consecutive reads 256 bytes apart. Gathering pays for
that traversal once and keeps later passes contiguous. Use `ToVector`
when locality or releasing the full recording matters more than peak
storage. These results do not predict the crossover on another machine.
