# Converting a 48 kHz recording to 32 kHz

Compile [Example 59](../../../examples/59_polyphase_resampling.pas)
from the repository root with Free Pascal 3.2.2.

```text
mkdir resample
fpc -B -O2 -FcUTF8 -Fusrc -FUresample -FEresample examples/59_polyphase_resampling.pas
```

Run `./resample/59_polyphase_resampling` on Linux or
`resample\59_polyphase_resampling.exe` on Windows.

```text
48000 Hz to 32000 Hz
Delay = 16.0 output samples (0.500 ms)
Predicted output including tail = 3233
Before flush = 3201, tail = 32, total = 3233
12 kHz amplitude = 1.00277585
20 kHz alias at 12 kHz = 0.00098272
polyphase resampling: success
```

The program compares the batch result with two uneven blocks and a final
flush, byte for byte. The 12 kHz tone is inside the retained band. The
separate 20 kHz tone aliases to 12 kHz after conversion. The second
amplitude measures the residual alias. The [measurement protocol](../../../tasks/plan-2.23.md#what-happens-with-2220)
excludes startup and tail samples from both projections.
