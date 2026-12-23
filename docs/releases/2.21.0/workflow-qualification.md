# Tracking position during a sensor outage

Build [example 57](../../../examples/57_sensor_dropout.pas) from the
repository root with FPC 3.2.2. Use a fresh output directory.

```text
mkdir dropout
fpc -B -O2 -FcUTF8 -Fusrc -FUdropout -FEdropout examples/57_sensor_dropout.pas
```

Run `./dropout/57_sensor_dropout` on Linux or
`.\dropout\57_sensor_dropout.exe` on Windows.

1. At 1.0 s the velocity sensor drops out. The two remaining channels
   appear in order 0, 2. Their measurement noise is correlated.
2. At 1.5 s only velocity is available. The position standard deviation
   is 0.4967 m. Two predictions without measurements increase it to
   0.6613 m and 0.8387 m. Both rows contribute zero log likelihood.
3. At 3.0 s all sensors return. Position reaches 4.4072 m with a standard
   deviation of 0.3991 m. Total log likelihood is -7.3451.

The last line must be `sensor dropout: success`. The [output contract](../../../examples/output-contracts.json)
checks each row. The [public tests](../../../tests/TestMaskedKalman.pas)
also cover exact full-data parity, ignored nonfinite placeholders,
independent outputs, invalid dimensions and late rollback.
