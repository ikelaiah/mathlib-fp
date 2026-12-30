# 2.25.0 execution checklist

- [x] Reproduce the cutoff ambiguity on 2.24.0 and define the [design contract](spec-2.25.md).
- [x] Add the two DSP operations, analytical fixtures, response measurements and a runnable streaming example.
- [x] Update the engineering and selection guides, capability inventory, roadmap and [library comparison](../docs/guides/topics/comparison.md).
- [x] Run Linux and Windows tests, output contracts, documentation checks and targeted fault detection. See [results](../benchmarks/fir-2.25.md#regression-checks).
- [x] Preview the next snapshot in an isolated source tree. Both generations were byte-identical, with five new advanced declarations and no changed or removed declarations.
- [ ] At candidate preparation regenerate the additive API snapshot twice, preserve all 3,443 existing declarations, remove the temporary interface digest and add release evidence.
- [ ] Follow [RELEASING.md](../RELEASING.md) for candidate qualification, review, publication and download checks.
