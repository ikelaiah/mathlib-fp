# Roadmap

> **North star:** mathlib-fp will earn its place as the default mathematics and
> numerical-computing library for Free Pascal: the first library newcomers can
> understand, the library experienced Pascal developers can trust, and the one
> library both groups can keep using as their problems grow.

Being the default is not a slogan or a function-count contest. It means that a
Free Pascal user can find mathlib-fp, download it directly, compile a useful
example within minutes, choose the right algorithm from approachable
documentation, and deploy the result without purchasing a licence, installing
a binary dependency, or calling through a foreign-language wrapper.

The following user promises are permanent release constraints:

1. **Free without qualification.** The complete library is MIT licensed for
   personal, academic, open-source, and commercial use. There are no licence
   keys, paid algorithm tiers, or field-of-use restrictions; modification and
   redistribution are permitted under the MIT terms.
2. **Free Pascal source, not a wrapper.** Every stable capability has a
   readable implementation compiled from Object Pascal source in this
   repository. Generated tables and optional adapters are permitted; a
   precompiled C/C++ core or foreign numerical runtime is never the only
   implementation.
3. **No third-party runtime dependencies.** A normal build needs only a
   supported Free Pascal installation and the standard units shipped with it.
   No DLL, SDK, service, package download, registration step, or network
   connection is required at build time or runtime.
4. **Documentation people can actually use.** Reviewed documentation is
   browsable on the web and usable offline as ordinary text/HTML. PDF may be an
   additional format, but never the only practical route. Tutorials, task
   guides, selection guides, API reference, runnable examples, and source
   comments are part of the product.

## Documentation information architecture milestone

The pre-capability documentation-readiness gate is complete: the maintained
site now leads with Start, task-oriented Guides, stable Reference material,
and current Project policies; release evidence is archived by version. This is
not a numerical or API release and does not alter target support claims.
5. **Easy before clever.** Common tasks have short, idiomatic APIs, helpful
   validation errors, sensible defaults, and examples that compile unchanged.
   Advanced controls, workspaces, and allocation-free paths remain available
   without burdening a first program.
6. **Useful end to end.** Domains share compatible types, conventions, and
   results so users can complete real scientific, statistical, financial, and
   engineering workflows without writing glue code between mathlib-fp units.

Correct, portable implementations come before architecture-specific
optimisation. Units remain independently usable rather than requiring one
monolithic import, but together they must feel like one coherent library.
Compatibility and documented migration paths protect existing users.

### Deliberate design boundaries

These boundaries are positive, reviewable constraints on the project's own
design choices, not criticism of other projects:

- **No mandatory foreign-language numerical core.** Every stable capability
  has a readable Object Pascal implementation in this repository; an optional
  adapter may supplement but never replace it.
- **No proprietary or paid algorithm tier in the stable library.** The MIT
  licensed library contains no licence-key or paid algorithm layer.
- **No external BLAS/LAPACK runtime as the sole implementation.** An external
  library may be an optional acceleration path only where a complete portable
  Pascal implementation also exists.
- **No hidden global mutable numerical state in ordinary stable APIs.** Stable
  numerical entry points must not depend on hidden mutable singleton state.
- **No terse historical naming where a clearer stable Pascal API can be
  offered.** Where a legacy name survives, it does so as an explicitly labelled
  compatibility path with a documented replacement.
- **Portable Pascal remains sufficient for complete functionality.** No
  capability may require an architecture-specific kernel, service, or foreign
  runtime to work at all.

## Product ambition

mathlib-fp is intended to meet four related needs in the Pascal ecosystem.

1. **The dependable standard numerical toolbox for Free Pascal.** It should
   combine accurate algorithms, explicit contracts, predictable releases, easy
   installation, and approachable learning material in one maintained project.
2. **Comprehensive numerical breadth in native Pascal.** The long-term coverage
   target includes dense and sparse linear algebra, interpolation and fitting,
   optimisation, FFT/DSP, statistics, data analysis, integration, nonlinear
   equations, ODEs, finance, geometry, and common engineering calculations.
3. **Productive, scalable numerical programming.** Expression-friendly real
   and complex vector/matrix arithmetic, reusable memory, serious
   decompositions and solvers, and portable performance should support both a
   short teaching program and a large production workload.
4. **Documentation and source that teach as well as serve.** A newcomer should
   be able to choose and use an algorithm safely, while an expert should be
   able to audit its mathematics, safeguards, complexity, ownership, and
   platform behavior from the documentation and code.

Success means completing common workflows, not merely accumulating entry
points. A broad library whose domains do not interoperate, a fast library that
needs an opaque binary, or a correct library that users cannot learn does not
meet the goal. Each stable release must update the capability inventory and
state important remaining gaps honestly.

“One library” does not mean that mathlib-fp must become a symbolic algebra
system, plotting framework, GUI toolkit, or clone of every specialist package.
It means Free Pascal users should not need a second general-purpose numerical
library to compensate for missing foundations, inaccessible documentation,
licensing restrictions, or incompatible data types.

## What “preferred” means for this project

The project should not call itself complete merely because it has many
functions. It must earn preference through the combination of:

- **time to first correct result** — a clean source archive, a one-screen
  program, and platform-specific instructions that work without guesswork;
- **mathematical trust** — published accuracy expectations, independent
  references, visible convergence outcomes, and regression tests for every
  corrected defect;
- **explainability** — clear selection guides, public contracts, algorithm
  references, and source comments that explain numerical decisions;
- **end-to-end usefulness** — compatible containers and result types that let
  callers finish realistic workflows without private conversions or solvers;
- **API coherence** — consistent naming, indexing, shape, ownership, error,
  tolerance, and result conventions across domains;
- **scalability** — algorithms and storage appropriate to small interactive
  problems and large dense, sparse, batched, streaming, or parallel workloads;
- **stability** — deliberate versioning, migration paths, reproducible results,
  and a public maturity level for each capability;
- **independence** — complete portable Pascal paths with no mandatory service,
  binary component, proprietary tool, package manager, or network connection.

Claims about accuracy, performance, breadth, ease of use, or readiness must be
supported by published evidence. Missing and experimental capabilities should
be easier to find than marketing language.

When priorities compete, use this order:

1. correct a silent wrong answer, unsafe contract, or portability defect;
2. remove a blocker from a documented end-to-end user workflow;
3. make an existing stable capability easier to find, learn, or use;
4. complete shared scalar, container, solver, and result foundations;
5. improve measured performance without weakening portability or clarity;
6. add isolated specialist functions.

This order keeps “more useful” tied to user outcomes rather than raw API size.

## How to read this roadmap

Versions below are **capability gates, not date promises**. A release ships when
its required algorithms, contracts, tests, documentation, and supported-
platform checks are ready. Proposed details may change after design work or
numerical evidence, but the dependency order should remain stable.

The project follows Semantic Versioning:

- patch releases correct defects, improve robustness, or clarify documentation
  without adding a planned family of public APIs;
- minor releases add backward-compatible capabilities;
- 1.x keeps established APIs working wherever correctness permits and provides
  adapters or deprecation notices for APIs that will change;
- 2.0.0 is the point at which the coherent replacement API becomes the default.
  A previously announced breaking change may be completed only after its
  documented minor-release runway; a breaking change is not required merely to
  justify the major version.

A 1.3.x maintenance release may therefore occur before 1.4.0, but GeometryLib
vector arithmetic is new public API and belongs to 1.4.0.

## Release sequence at a glance

| Release | Numerical outcome | User-facing outcome |
| --- | --- | --- |
| 1.3.0 | Complex scalars and allocation-light real/complex vector kernels | Documented native complex/vector workflows with compatible FFT paths |
| 1.4.0 | Ergonomic and consistent 2-D/3-D geometry vector arithmetic | Natural operators, runnable examples, and explicit edge-case behaviour |
| 1.5.0 | Typed contiguous scalar, vector, and dense matrix foundation | Five-minute install path, searchable documentation baseline, and concise solve examples |
| 1.6.0 | Dependable typed dense decompositions and direct solvers | “Choose a dense solver” guidance, reusable factors, and inspectable diagnostics |
| 1.7.0 | Interpolation, fitting, advanced numerics, and optimisation | End-to-end modelling recipes with convergence and diagnostic guidance |
| 1.8.0 | Applied numerics, interchange, tooling, and performance maturity | Portable data workflows, reproducible benchmarks, and mature package/distribution paths |
| 1.9.0 | Typed structured/sparse linear algebra and matrix-free iterative solvers | Large-problem workflows with bounded storage, verified contracts, and a 2.0 migration preview |
| 1.9.1 | Stabilisation and documentation delivery | A dependable 1.9 release, versioned web/offline documentation, and verified first-use paths |
| 1.9.2 | Beginner learning path | Short task-oriented recipes and a clear double-real path before advanced controls |
| 1.9.3 | Complete 2.0 API decision | A curated all-domain primary surface with every compatibility decision resolved |
| 1.9.4 | Numerical trust closure | Independent references, adversarial cases, and published accuracy/failure budgets |
| 1.9.5 | Predictable performance | Reproducible time/allocation baselines and evidence-led internal optimisation |
| 1.9.6 | Portability and distribution | Clean archives, offline use, and a current evidence-backed support matrix |
| 1.9.7 | Migration and compatibility rehearsal | Complete 1.x mappings and a tested compatibility-package plan |
| 1.9.8 | Representative workflow qualification | Multi-domain applications with reproducible clean-archive workflow evidence |
| 1.9.9 | Final 1.9.x convergence handoff | Closed 1.10.0 capability manifest, complete evidence, and no unresolved API decisions |
| 1.10.0 | Additive API completion and final 2.0 freeze | Approved missing conveniences, including 2-D vector rotation, followed by release-candidate qualification and soak |
| 2.0.0 | Unified stable API, complete migration, and documented capability baseline | A proven free, native, dependency-free default for core Free Pascal numerical work |
| 2.1 scope (included in 2.2.0) | Special Functions II | Bessel, elliptic, exponential-integral, and a bounded hypergeometric baseline with cited budgets |
| 2.2.0 | Nonsymmetric and generalised spectral algebra | Hessenberg/Schur foundation with ordering, convergence, residual, and failure contracts |
| 2.3.0 | Stiff and implicit ODEs | A documented stiff-solver baseline with Jacobian, tolerance, and convergence diagnostics |
| 2.4.0 | Sparse Direct II | Fill-reducing ordering, reusable symbolic analysis, and sparse numeric factors |
| 2.5.0 | Reusable spectral processing | Prepared FFT/STFT execution and inverse STFT with bounded workspace and performance evidence |
| 2.5.1 | Documentation-only maintenance | Current release guidance, retained 2.5.0 technical evidence, and updated release roadmap |
| 2.6.0 | Signal Processing II | Stable SOS IIR filter design/application with response, state, and stability diagnostics |
| 2.7.0 | Statistics II | Logistic and Poisson generalized linear models with convergence and failure diagnostics |
| 2.8.0 | Data Analysis II | A validated PLS regression workflow for correlated multivariate data |
| 2.9.0 | Optimization II | A deterministic bounded global-search baseline with explicit budgets and termination status |
| 2.10.0 | Shared validation splits and grouped model selection | Compare models on explicit, reproducible training/validation rows |
| 2.11.0 | Chronological model validation | Evaluate future observations with rolling or expanding training windows |
| 2.12.0 | GLM offsets and Poisson exposure | Model counts collected over unequal observation periods |
| 2.13.0 | GLM frequency weights | Fit repeated observations without physically duplicating rows |
| 2.14.0 | GLM and PLS prediction persistence | Save, reload, and deploy fitted prediction models |
| 2.15.0 | Parallel dense kernels | Opt-in multithreaded dense multiplication that reproduces serial results |
| 2.16.0 | Special Functions III | Digamma/polygamma, zeta, Lambert W, integer-order Bessel, and Airy functions with measured budgets |
| 2.17.0 | Exact big integers and rationals | Exact integer and fraction arithmetic without fixed-width overflow |
| 2.18.0 | Wavelets and DCT | Multi-level Daubechies transforms and DCT-II/III on reusable spectral plans |
| 2.19.0 | Opt-in SSE2 Double multiplication | Faster x86-64 dense products where measured, with the portable path as oracle |
| 2.20.0 | Truncated PCA | Extract leading components with measured resource savings |
| 2.21.0 | Masked Kalman filtering | Track a state through missing sensor readings |
| 2.22.0 | Fixed-interval Kalman smoothing | Refine a historical trajectory after readings resume |
| 2.23.0 | Rational polyphase resampling | Convert a signal in uneven blocks with filtering and a known delay |
| 2.24.0 | Streaming DSP checkpoints | Resume filtering and rate conversion across a process restart |
| 2.25.0 | FIR design and response in hertz | Choose a delay and measure gain and phase at selected frequencies |
| 2.26.0 | Multidimensional arrays | Apply per-channel calibration across samples and trials |
| 2.27.0 | Single-axis array reductions | Center each channel within a trial and find its peak sample |
| 2.28.0 | Axis permutation | Convert channel-first recordings into trial matrices |
| 2.29.0 | Multi-axis statistics | Compute a channel baseline and spread across trials and samples |
| 2.29.1 | Small upper tails | Preserve small gamma and chi-squared probabilities when the CDF rounds to one |
| 2.30.0 | Direct log upper tails | Report log p-values after ordinary underflow |
| 2.31.0 | Reusable real vectors | Calibrate a channel and preserve the previous log report on failure |
| 2.32.0 | Strided real channels | Reduce one sensor directly and choose when to gather |
| 2.33.0 | Opt-in AVX2 products | Process four Double columns with CPU and OS checks |
| 2.34.0 | Reusable Double workers | Keep helpers across synchronous matrix products |
| 2.35.0 | Repeated linear solves | Speed up Double LU and Cholesky substitution without changing the API |
| 2.36–2.39 (proposed) | [Performance and productivity](#priorities-for-230-through-30) | Test complete numerical workflows against named baselines |
| 3.0.0 (unassigned major gate) | Compatibility review | A deliberate API migration only where previously announced breaking changes are still needed |

The 2.1 and 2.2 scopes shipped in 2.2.0, stiff integration shipped in 2.3.0,
Sparse Direct II shipped in 2.4.0, and reusable spectral processing shipped in
2.5.0. Version 2.5.1 was a documentation-only patch; 2.6.0 completed the
Signal Processing II gate, 2.7.0 completed Statistics II, 2.8.0 completed
Data Analysis II, and 2.9.0 completes Optimization II. Versions 2.10.0–2.14.0
completed validation and deployment workflows. The post-2.14 priority review
re-sequenced 2.15.0–2.20.0 toward gaps recorded on the
[comparison page](../guides/topics/comparison.md): parallel and SIMD execution,
special-function breadth, exact arbitrary-size arithmetic, wavelets and DCT, and
truncated decompositions. Versions 2.21.0 and 2.22.0 delivered the
previously deferred state-estimation workflows. Sample-rate conversion
is [included in 2.23.0](../../tasks/plan-2.23.md).
The 2.15.0 source tree includes opt-in parallel dense multiplication. The
[release checklist](../../tasks/todo-2.15.md) tracks publication and artifact
verification. Version 2.16.0 delivers Special Functions III. Later scopes
may be reordered, split, or deferred based on the activation gates below. The
3.0.0 gate remains unassigned.

## Implementation discipline

This roadmap describes a sequence of release outcomes, not one implementation
task. Work should proceed one release and one reviewable change at a time.

- Only the release marked **Next release** is the active release target.
  Later planned releases provide architectural direction and should not be
  implemented opportunistically.
- Before adding a public type or changing storage, document ownership, aliasing,
  mutation, indexing, shape, error, and compatibility decisions.
- Add or change tests and public documentation in the same change as the
  implementation. Do not leave them as end-of-release cleanup.
- Prefer shared kernels over private copies, but remove an existing
  implementation only after behavioral and numerical equivalence is tested.
- Do not invent final public names, layouts, or deprecations from roadmap prose
  alone. Resolve them in a focused design issue or reviewable implementation
  change.
- Keep each change small enough that its numerical assumptions, compatibility,
  and performance consequences can be reviewed independently.

## Continuous adoption track

Installation, documentation, and usability are release work, not a 2.0 cleanup
phase. The following track starts now and applies to every future stable
release alongside its numerical scope.

### Distribution and installation

- Publish source archives and checksums on GitHub with direct links from the
  README. Downloading a release must not require an account, custom downloader,
  package manager, or JavaScript-only file browser.
- Keep direct source use first-class: adding `src/` to the unit path is enough
  to compile a basic program, with no configure step or generated source.
- Keep the Lazarus package tested and versioned with the library. Direct source
  use remains canonical. Package-manager metadata is out of scope unless a
  future tool demonstrates active maintenance, meaningful adoption, and a
  reproducible installation workflow.
- Test release archives after clean extraction on supported Windows and Unix
  targets, using only a supported FPC installation and with network access
  unavailable.
- Run a dependency audit before release. Stable numerical units must not load
  third-party DLLs, invoke external programs, contact services, or require
  optional packages transitively.
- Document supported compiler, OS, CPU, and precision combinations in one
  obvious support matrix rather than scattering qualifications across guides.

### Documentation and discoverability

- Establish searchable, versioned, static web documentation during the 1.5
  cycle and preserve the same reviewed content in the repository for offline
  use. HTML and PDF builds may be generated from it.
- Give every domain a landing page with a 60-second example, common tasks,
  “choose an algorithm” guidance, links to complete API contracts, and clearly
  labelled maturity and limitations.
- Maintain both a symbol index and a problem-oriented algorithm index. A user
  who knows “least-squares fit” but not the Pascal identifier should still find
  the right entry point.
- Compile and run every published example in CI. Code copied from the current
  documentation must work with the corresponding release archive.
- Add realistic cookbook workflows that cross domain boundaries and interpret
  their results. Examples should demonstrate safe choices and failure handling,
  not only happy-path syntax.
- Publish focused migration notes for widely used Pascal numerical APIs when
  users request them and a responsible semantic mapping exists. State
  differences instead of promising drop-in compatibility.
- Propose a future `Coming from ALGLIB-Pascal` migration note alongside the
  existing NumLib and LMath/DMath mappings. It must explain conceptual
  mappings, state ownership/type/default differences, and never promise
  drop-in compatibility unless equivalence is actually proven.

### API and first-use experience

- Common tasks should require only the relevant `uses` entry, data, and
  operation. Stable numerical code must not require global registration,
  framework startup, a GUI component, or hidden mutable singleton state.
- Provide task-level entry points with consistent names and defaults while
  preserving lower-level configuration and reusable-workspace APIs for expert
  use.
- Use shared scalar, vector, matrix, status, and option types across domains.
  Public examples must not contain glue conversions that the library itself
  should provide.
- Make errors actionable: identify the operation, invalid parameter or shape,
  expected condition, and terminology used by the relevant guide.
- Document allocation and copying without forcing beginners to manage
  workspaces. Show the simple API first and the repeated/high-performance form
  beside it where the distinction matters.
- Review naming and overloads through small runnable programs. If an ordinary
  workflow reads awkwardly in Pascal, API design is not complete.

### Adoption gate for every stable release

- A new user can go from the release page to a correctly running documented
  example in no more than five minutes on a primary supported platform.
- The quick start is validated from the packaged release, not a maintainer's
  configured checkout.
- Every new stable public symbol has an API contract, and every new algorithm
  family has selection guidance plus at least one runnable example.
- Representative workflows build and run with no network, foreign binary,
  licence key, or third-party runtime package.
- Documentation search, links, code blocks, public-symbol coverage, and example
  execution pass automated checks.
- Release notes state user-visible additions, migration concerns, maturity
  changes, known limitations, and the exact evidence behind accuracy or
  performance claims.

## Completed releases

Releases from 1.2.0 through 1.9.9 are shipped and remain source-compatible
through the current line. The table records the primary numerical and
user-facing outcome of each release; the detailed scope, completion gate, and
qualification evidence for each release lives in its own release-specific
documents rather than in this roadmap.

| Version | Release date | Outcome | Release notes |
| ------- | ------------ | ------- | ------------- |
| 1.2.0 | 2026-07-18 | Initial shared-type release: numeric types, real symmetric eigendecomposition, matrix powers, and seeded random/bootstrap paths | [notes](../releases/1.2.0/release-notes.md) |
| 1.2.1 | 2026-07-18 | Canonical terminology guide, public API naming inventory, and aligned README/FAQ/guides | [notes](../releases/1.2.1/release-notes.md) |
| 1.2.2 | 2026-07-18 | MathBase and NumericsLib walkthroughs; a runnable program and index for every documented domain | [notes](../releases/1.2.2/release-notes.md) |
| 1.2.3 | 2026-07-21 | Correctness and robustness release: special-function accuracy, convergence and tail behaviour, and overflow/underflow/cancellation removal | [notes](../releases/1.2.3/release-notes.md) |
| 1.3.0 | 2026-07-23 | Complex-number and vector foundation (`TComplex`, real/complex vector kernels) for later algebra and signal processing | [notes](../releases/1.3.0/release-notes.md) |
| 1.4.0 | 2026-07-25 | GeometryLib fixed-size vector arithmetic through natural operators | [notes](../releases/1.4.0/release-notes.md) |
| 1.5.0 | 2026-07-26 | Typed contiguous real/complex scalar, vector, and dense-matrix foundation with a direct `Solve` path | [notes](../releases/1.5.0/release-notes.md) |
| 1.6.0 | 2026-07-27 | Dependable typed dense linear algebra: LU/QR/CPQR/SVD and symmetric/Hermitian eigensystems with direct solves | [notes](../releases/1.6.0/release-notes.md) |
| 1.7.0 | 2026-07-30 | Numerical modelling and optimisation: interpolation, fitting, integration, equations, ODEs, differentiation, and optimisation | [notes](../releases/1.7.0/release-notes.md) |
| 1.8.0 | 2026-07-30 | Applied numerics, tooling, and performance maturity: FFT/DSP, probability/statistics, data analysis/time series, and interchange | [notes](../releases/1.8.0/release-notes.md) |
| 1.9.0 | 2026-08-01 | Scalable linear algebra and API convergence: typed structured/sparse storage, operators, iterative solvers, preconditioning, and 2.0 conventions | [notes](../releases/1.9.0/release-notes.md) |
| 1.9.1 | 2026-08-02 | Stabilisation and documentation delivery: 1.9.0 triage and versioned web/offline documentation | [notes](../releases/1.9.1/release-notes.md) |
| 1.9.2 | 2026-08-02 | Beginner learning path: runnable examples, common tasks, and choose-an-algorithm guidance for every domain | [notes](../releases/1.9.2/release-notes.md) |
| 1.9.3 | 2026-08-04 | Complete 2.0 API decision: all-domain classification and resolved compatibility decisions | [notes](../releases/1.9.3/release-notes.md) |
| 1.9.4 | 2026-08-10 | Numerical trust closure: independent references, adversarial cases, and published accuracy/failure budgets | [notes](../releases/1.9.4/release-notes.md) |
| 1.9.5 | 2026-08-11 | Predictable performance: reproducible time/allocation baselines and evidence-led optimisation | [notes](../releases/1.9.5/release-notes.md) |
| 1.9.6 | 2026-08-11 | Portability and distribution: clean archives, offline use, and an evidence-backed support matrix | [notes](../releases/1.9.6/release-notes.md) |
| 1.9.7 | 2026-08-12 | Migration and compatibility rehearsal: complete 1.x mappings and a tested compatibility plan | [notes](../releases/1.9.7/release-notes.md) |
| 1.9.8 | 2026-08-16 | Representative workflow qualification: multi-domain applications with clean-archive workflow evidence | [notes](../releases/1.9.8/release-notes.md) |
| 1.9.9 | 2026-08-17 | Final 1.9.x convergence handoff: closed 1.10.0 capability manifest and complete evidence | [notes](../releases/1.9.9/release-notes.md) |
| 1.10.0 | 2026-08-19 | Additive API completion and final 2.0 freeze: `TVector2D.Rotate`, no-deprecation closure, and frozen 2.0 candidate | [notes](../releases/1.10.0/release-notes.md) |
| 2.0.0 | 2026-09-21 | Stable native numerical platform: frozen API promoted after two RC cycles, exercised soak, and Linux/Windows clean-archive qualification | [notes](../releases/2.0.0/release-notes.md) |
| 2.2.0 | 2026-09-27 | Bounded real special functions and dense nonsymmetric/generalized spectral algebra, qualified from checksummed Linux and Windows archives | [notes](../releases/2.2.0/release-notes.md) |

Detailed historical evidence for each release remains in the corresponding
`RELEASE_NOTES_<version>.md`, `PR_NOTES_<version>.md`, `QUALIFICATION_<version>.md`,
and release-evidence documents. These remain normative release-handoff inputs
and may be physically archived only after the 2.0 handoff; they are not moved
or archived during normal maintenance.

## 1.9.x convergence contract

The 1.9.x line is the adoption, compatibility, and trust runway between the
large additive 1.9.0 milestone and the 2.0 stability commitment. Its purpose is
to prove and curate the capabilities already shipped, not to consume patch
numbers with unrelated algorithm families.

- A 1.9.x release may correct defects, strengthen validation and numerical
  safeguards, improve a non-public implementation, add tests/fixtures,
  publish documentation and examples, improve tooling, or qualify an existing
  path on another target without changing its public contract.
- A new public algorithm family, type, or convenience surface that applications
  are expected to depend on is a minor-version capability and belongs in
  1.10.0 rather than being hidden inside a 1.9.x patch.
- The 1.9 API snapshot remains the compatibility baseline. Any interface change
  requires a documented correctness or compatibility reason, an exact snapshot
  diff, migration impact, and the same declaration/documentation checks as a
  minor release.
- Later entries below are planning gates. Only the release marked **Next
  release** is active; work is not pulled forward merely because it is
  convenient to bundle with another fix.
- Passing a gate requires evidence from a clean release archive. A count of
  functions, tests, pages, or examples does not substitute for the stated user
  and numerical outcome.

## 1.10.0 freeze handoff

Version 1.10.0 is the backward-compatible minor release that implemented the
closed 1.9.9 convergence manifest and froze the code, API, documentation,
support claims, migration material, qualification procedure, and distribution
artifacts promoted to 2.0. It added exactly one public declaration,
`TVector2D.Rotate(const Angle: Double): TVector2D` in `GeometryLib.Geometry`
— an allocation-free value rotation by radians (counter-clockwise for positive
angles) that leaves the source unmodified, returns the exact zero vector for
the zero vector, and conserves magnitude within a stated tolerance. The
deprecation decision closed as **no-deprecation**: 1.10.0 marked no alias or
compatibility declaration as deprecated, removed, or moved, and retained full
1.x source compatibility. The historical 1.9 public-API baseline
([`public-api-1.9.json`](../public-api-1.9.json)) was kept immutable, and the
addition was captured in a new current snapshot
([`public-api-1.10.0.json`](../public-api-1.10.0.json)) with an explicit
1.9.9-to-1.10.0 diff rather than a mutated historical baseline. Version 1.9.9,
the final 1.9.x convergence handoff, had closed that manifest in advance. See
the completed-releases table above and the
[1.10.0 release notes](../releases/1.10.0/release-notes.md) and
[qualification record](../releases/1.10.0/qualification.md).

## Earlier release: 2.2.0 — Special functions and spectral algebra

Version 2.2.0 was the previous published stable release. It delivered the
completed 2.1 special-functions and 2.2 spectral-algebra scopes, with bounded
real domains, accuracy and convergence contracts, and Linux/Windows
clean-archive qualification. See the [release notes](../releases/2.2.0/release-notes.md)
and [qualification record](../releases/2.2.0/qualification.md).

## Previous release: 2.0.0 — Stable native numerical platform

Version 2.0.0 was the first published 2.x stable release. It is a quality and
API graduation, not an arbitrary rewrite: it was published after the additive
1.x foundations had been used by the
higher-level libraries, the migration path is proven, and the 1.x convergence
gates through 1.10.0 were complete. The promoted `v2.0.0-rc.2` passed the
Linux and Windows clean-archive qualification after the exercised soak.
Because 1.10.0 froze the promoted 2.0 surface, publication added no algorithm
or public API design. The detailed 2.0 record — public-API and compatibility boundary,
capability baseline, non-goals, documentation readiness, and completion gate —
is documented in the `2.0.0` section below.

## 2.0.0 — Stable native numerical platform

Version 2.0.0 is a quality and API graduation, not an excuse for an arbitrary
rewrite. It ships only when the additive 1.x foundations have been used by
the higher-level libraries, their migration path is proven, and the 1.x
convergence gates through 1.10.0 are complete. Version 2.0.0 does not need a
breaking change to justify its number: the major-version promise is that the
curated native API is coherent, documented, qualified, and stable enough for
long-term use.

### Public API and compatibility boundary

- Make the contiguous real/complex value types and shared result/configuration
  conventions the primary documented API.
- Do not remove a maintained 1.x API merely because the major version permits
  it. In the absence of a prior 1.x minor-release deprecation period, retain it
  in place or through the tested compatibility surface for the 2.x line.
- Remove or isolate a 1.x API only after a documented replacement, complete
  migration examples, representative consumer testing, and at least one prior
  minor-release deprecation period. Formal removals are not a 2.0 requirement.
- For duplicate aliases that completed that deprecation runway, either remove
  them from the primary 2.0 API or move them into the tested compatibility
  package; retain them when the migration or packaging evidence is incomplete.
- Keep a clearly named compatibility package when doing so is practical and
  does not compromise the new API's ownership or numerical semantics.
- Standardise naming, indexing, shape rules, exceptions, result statuses,
  tolerance controls, cancellation hooks, progress callbacks, RNG ownership,
  and thread-safety language across domains.
- Publish a complete 1.x-to-2.0 migration guide and machine-checkable public-API
  surface tests.

### 2.0 capability baseline

- Common dense, structured, and sparse real/complex linear-algebra workflows
  must run without an external DLL: construction, arithmetic, decompositions,
  direct and iterative solves, least squares, full/partial eigensystems, and
  condition/rank analysis.
- Single and double precision must be usable end-to-end in their documented
  capability set. Platform-dependent extended precision must never be presented
  as a portable substitute.
- Common numerical-analysis workflows must include stable interpolation and
  fitting, differentiation, integration, equations, ODEs, and
  unconstrained/constrained optimisation with inspectable outcomes.
- The stable optimisation baseline must cover linear, convex quadratic,
  quadratically/cone-constrained, smooth nonlinear, nonlinear least-squares,
  and derivative-free problems. Global, multiobjective, and mixed-integer
  capabilities count only if their bounds and termination claims pass their
  dedicated maturity gates.
- Common scientific workflows must include FFT/convolution/filtering,
  probability/statistics, regression, clustering/dimensionality reduction, and
  time-series foundations.
- Scalar special functions, random generation, parsing/formatting, interchange,
  and model/state persistence must support those workflows without undocumented
  private substitutes.
- Every supported capability must have a portable Pascal implementation. An
  optional faster kernel may supplement but never replace it.
- Remaining gaps against the documented 2.0 capability baseline must be listed
  explicitly by algorithm family, scale, platform, and performance impact. No
  vague completeness claim should replace that evidence.

### Explicit 2.0 non-goals

- mathlib-fp is a numerical library, not a symbolic algebra system, plotting
  framework, IDE, audio-driver stack, or distributed-computing platform.
- GPU, vendor-library, and platform-GUI integrations may be optional adapters;
  none is required for the complete portable capability set.
- No release promises the fastest implementation on every workload or bitwise
  identity across different floating-point precisions and instruction paths.
- A solver family that has not met its correctness, diagnostics, scalability,
  and termination gates remains experimental even if code for it exists.
- Post-2.0 capability gates exist precisely so that 2.0 does not absorb
  unfinished future families; any future numerical family is planned and
  qualified in its own gate rather than pulled into the 2.0 baseline.

### Documentation accuracy and release readiness

- This section completes and verifies the continuous adoption track; it does
  not defer documentation, packaging, or first-use work until 2.0.
- Documentation completeness is not sufficient. An incorrect signature,
  default, formula, unit, shape, ownership rule, convergence claim, complexity,
  limitation, or migration instruction is a release-blocking product defect.
- Every public symbol is indexed and documented; every domain has a quick
  start, selection guide, API reference, error/convergence guide, and runnable
  examples.
- Audit every stable API contract against the compiled public declaration,
  implementation, and tests. Mechanically compare symbols, overloads, defaults,
  types, deprecations, and supported scalar/shape combinations wherever
  practical, and record the remaining human-reviewed semantic fields.
- Verify that algorithm descriptions and selection guides state the
  implementation actually shipped: assumptions, formulas, units, indexing,
  ownership, mutation, aliasing, tolerances, stopping tests, error/status
  behavior, workspace and complexity bounds, thread safety, and unsupported
  cases.
- Require every numerical-accuracy, convergence, determinism, memory, and
  performance claim to identify reproducible evidence and its precision,
  dataset, tolerance, compiler, platform, and comparison conditions. Remove or
  qualify claims that the release evidence does not support.
- Check consistency among API references, task and selection guides,
  source comments, examples, migration material, capability data, support
  matrices, release notes, and qualification reports. The least mature or most
  restrictive truthful statement governs until the discrepancy is resolved.
- Publish searchable, versioned documentation as a static website and an
  offline archive generated from the same reviewed sources and tagged release
  tree. A versioned documentation site must not silently describe another
  release's API.
- Representative multi-domain applications demonstrate realistic data flow,
  not just isolated one-function calls.
- Documentation CI checks links, public-symbol coverage, code-block syntax, and
  compilation/execution of every runnable example and command from a clean
  release archive.
- Supported platforms have clean install/build instructions, CI, checksummed
  release archives, and a published support matrix. Provide a tested Lazarus
  package in addition to direct source use. Package-manager integration is not
  a release requirement and may be considered only for demonstrably maintained
  tooling.
- Assign compiler/OS/CPU combinations to support tiers: primary targets run the
  full suite on each change; secondary targets receive scheduled compile/test
  qualification with their limitations and last successful run published.
- Numerical validation reports cover reference accuracy, residuals,
  reconstruction, difficult-scale cases, deterministic behavior, and known
  limitations.
- Performance reports include reproducible hardware/compiler settings and
  compare algorithms and allocation behavior fairly.
- An algorithm-provenance and licence review confirms that implementations,
  reference fixtures, examples, and documentation can be distributed under the
  project licence.
- The release includes a maintenance policy for 2.x, deprecation rules, and
  criteria for accepting new domains without weakening the core.

### 2.0.0 completion gate

- A new Free Pascal user can discover, install, learn, and successfully use the
  library from its documentation without reading implementation units first.
- A production user can determine numerical assumptions, complexity,
  allocation, thread-safety, failure, and compatibility behavior before calling
  an API.
- The complete suite passes normal, optimized, runtime-checked, and memory-
  checked configurations on the supported platform matrix.
- Accuracy budgets, performance-regression limits, public-symbol documentation,
  and capability maturity are evaluated mechanically where practical and
  published in the release qualification report.
- The final documentation audit has no unresolved mismatch that could cause an
  incorrect result, unsafe ownership or concurrency use, an invalid algorithm
  choice, or a failed 1.x migration. Lesser known documentation defects are
  listed with scope and workarounds rather than hidden.
- API references, guides, examples, source comments, capability data, release
  notes, and qualification evidence agree on the stable surface, maturity,
  supported platforms, limitations, and measured claims.
- At least two release-candidate cycles and a 30–60 day exercised soak validate
  clean installation, the complete documentation set, migration guide, and
  representative workflows from release archives rather than a developer
  checkout.
- Any compatibility removal has the required prior minor-release runway and
  complete migration coverage; no removal is required for 2.0, and no known
  correctness defect is being hidden to meet a version target.
- The capability inventory demonstrates that mathlib-fp is a credible native,
  free default for core numerical and scientific Free Pascal workflows.

## Development order

The project grows in three layers. Each layer remains useful on its own.

1. **Reliable scalar and storage kernel** — elementary and special functions,
   probability tails, numeric limits, stable reductions, contiguous data,
   ownership, and shared validation contracts.
2. **Matrix/vector engine** — real and complex dense/sparse arithmetic,
   reusable workspaces, views, decompositions, solvers, and expression-friendly
   APIs implemented in Pascal.
3. **Algorithm breadth** — fitting, interpolation, FFT/convolution, statistics,
   optimisation, differential equations, data analysis, and geometry built on
   the same kernels.

This order is deliberate: adding many entry points before the scalar,
storage, and linear-algebra foundations are dependable would multiply
numerical defects and duplicate private solvers.

## 2.x surface-area discipline

New stable public API is a permanent maintenance cost and must justify itself
through shared foundations, fit with the naming and type model, a clear user
workflow, numerical evidence, documentation, examples, testing,
migration/compatibility consequences, and realistic maintainer comprehension.

- A new algorithm is not automatically a new public type.
- A competitor having a feature is not sufficient justification.
- One coherent family is preferable to many thin wrappers.
- New stable surface should grow more slowly than internal implementation
  capability where possible.

There is no numerical quota for deprecations or removals. Existing stable API
is removed only when justified by correctness, safety, unsustainable design,
or an established deprecation/migration process; no API needs to die merely
because a new major version exists.

## Capability inventory and maturity

The project should maintain a machine-readable capability inventory that also
drives a human-readable status page. Each public algorithm family records:

- unit and public entry points;
- maturity (`experimental`, `stable`, or `deprecated`);
- supported scalar types, shapes, storage formats, and platforms;
- mathematical assumptions and unsupported cases;
- complexity and important memory/workspace behavior;
- accuracy or residual targets and the reference datasets used;
- parallel/SIMD availability and deterministic behavior;
- documentation, example, benchmark, and test locations;
- known limitations, open correctness issues, and planned replacement where
  applicable.

`Experimental` APIs may change and must be visibly labelled in source and
documentation. `Stable` requires the full quality, documentation, portability,
and compatibility contracts. `Deprecated` requires a replacement and migration
path. Only stable capabilities count toward a release's completeness claims.

The inventory should prevent three recurring failure modes: a method name being
mistaken for a production-quality implementation, platform-specific support
being described as universal, and an example-only feature becoming a permanent
API accidentally.

Every `Unsupported` capability family must eventually identify one of: a
committed post-2.0 capability gate, a candidate capability lane, or
`no current plan` with a concise reason. Readers can then distinguish
unsupported but planned, unsupported and under consideration, and unsupported
with no current plan. CI enforcement of this routing is future work.

## Quality contract

An operation is not considered complete merely because it returns a value for
a typical example. Depending on the algorithm, it should also have:

- published reference values across small, ordinary, and extreme scales;
- algebraic/property checks and residual or reconstruction tests;
- explicit dimension, finite-value, and mathematical-domain validation;
- scale-aware stopping criteria and a visible non-convergence outcome;
- a precision-appropriate accuracy, residual, or backward-error budget rather
  than one global decimal tolerance;
- defined NaN, Infinity, signed-zero, empty-input, singular, and degenerate
  behavior;
- deterministic seeded behavior for randomized algorithms;
- allocation, aliasing, ownership, reentrancy, and thread-safety contracts;
- cancellation/progress behavior for long-running operations and a guarantee
  that validation failure does not leave a partially modified destination;
- Win32, Win64, and Unix compilation coverage where supported by CI;
- a benchmark for performance-relevant code that does not weaken correctness
  tests.

Reference fixtures may be generated or checked with independent high-precision
tools during development, but the released library and normal test suite must
not require a proprietary product, external numerical DLL, or network service.

## Reliability and verification programme

Reliability is a continuous engineering programme, not a test-count milestone.
Every algorithm family should use the relevant parts of this verification
stack:

1. **Provenance and design review** — record the mathematical source,
   derivation or adaptation, licence compatibility, expected conditioning,
   invariants, and rejected alternatives before or alongside implementation.
2. **Independent references** — compare against published tables,
   high-precision calculations, exact cases, or independently generated
   fixtures across ordinary and adversarial scales.
3. **Structural tests** — check identities, symmetry, monotonicity,
   conservation, reconstruction, residuals, orthogonality, feasibility, and
   other properties that remain meaningful beyond a fixed example.
4. **Metamorphic and randomized tests** — use reproducible seeds to exercise
   transformations such as scaling, permutation, translation, conjugation, and
   equivalent problem formulations.
5. **Robustness tests** — cover invalid dimensions, ragged storage, aliasing,
   exhausted iterations, allocation limits, malformed persistence input,
   callback failures, cancellation, and non-finite values.
6. **Concurrency and memory tests** — run reentrant calls concurrently and use
   runtime checks, heap tracing, leak detection, and bounded-workspace tests.
7. **Cross-target tests** — compare supported compiler versions, optimisation
   levels, CPU widths, instruction paths, operating systems, and floating-point
   modes where they can alter results.
8. **Regression permanence** — every confirmed defect receives the smallest
   useful reproducer and keeps that test after the implementation changes.

Development-only differential tests may use external tools to create fixtures,
but checked-in expected data must record how it was produced and be reviewable
without that tool. Sampled mutation testing or deliberate fault injection
should be used to confirm that important test groups fail when core numerical
logic is corrupted.

Before each stable release, publish a qualification summary containing the
supported target matrix, test configurations, known failures, accuracy results,
benchmark deltas, capability maturity changes, and unresolved high-risk gaps.
No increase in function or test count compensates for a known silent-wrong-
answer defect.

## Documentation and source-comment contract

Documentation is a feature, not release polish. A public operation is complete
only when a caller can discover when and how to use it safely.

- Organise documentation into tutorials, task-oriented how-to guides,
  conceptual explanations/selection guides, and precise API reference. Do not
  force one page to serve all four purposes.
- API documentation states purpose, parameters, return values, mathematical
  definition, indexing/shape conventions, mutation/allocation behavior,
  errors/statuses, edge cases, complexity, workspace, and thread-safety.
- Selection guides compare related algorithms and explain assumptions,
  complexity, accuracy, convergence, and failure modes in plain language.
- Examples start small, remain runnable, and include interpretation of the
  result. Larger cookbook examples join multiple units in realistic workflows.
- Maintain a searchable symbol/algorithm index, glossary, notation guide, and
  “choose an algorithm” paths for readers who know the problem but not the API
  name.
- Source comments explain the algorithm, invariants, numerical safeguards,
  references, and non-obvious design decisions. They should explain *why*, not
  paraphrase each line of Pascal.
- Comment quality is judged by auditability, not comment count. Generated or
  repetitive narration must not obscure the invariant or formula that matters.
- Every important numerical algorithm cites an appropriate paper, textbook, or
  openly accessible technical reference where practical.
- Every stable algorithm family, where applicable, has a documented
  `Background and references` section covering what mathematical problem the
  algorithm solves, the important mathematical idea, numerical safeguards and
  why they exist, assumptions and limitations, further reading, and open or
  otherwise appropriate references where practical. AMath/DAMath's documented
  implementation-note and reference approach is a model for this material;
  mathlib-fp does not claim an identical structure or copy its text.
- Documentation names known limitations directly; an unsupported case is not
  hidden behind a generic error or omitted from the reference page.
- Error and convergence messages should identify the operation, violated
  condition, and relevant value/shape when safe, then point to the same
  terminology used by the reference documentation.
- Documentation CI checks internal/external links, duplicate/stale public
  symbols, code-block syntax, examples, and release-version references.
- Public documentation and code comments are reviewed alongside implementation
  and tests, and stale examples are treated as defects.

## Post-2.0 capability programme

Post-2.0 milestones are **capability gates, not dates**. A gate ships when its
algorithms, contracts, tests, documentation, and maintenance review are ready;
it is not scheduled by the calendar. Dependency order matters more than
version-number aesthetics: each gate builds on foundations that earlier gates
and the 2.0 baseline make dependable.

Only the named release gates below are committed roadmap directions. The candidate
lanes that follow are possibilities to be activated, split, reordered, or
rejected after a design and maintenance review; listing a lane is not a promise
to ship it. A capability is not complete merely because an implementation
exists — it must also meet the numerical, documentation, portability, and
maintenance contracts this roadmap applies to every stable family.

## Delivered in v2.2.0

The 2.1 Special Functions II scope and the 2.2 nonsymmetric and generalised
spectral algebra scope shipped in v2.2.0. See the
[v2.2.0 release notes](../releases/2.2.0/release-notes.md) for the delivered
surface and qualification evidence.

### 2.2 — Nonsymmetric and generalised spectral algebra

Scope:

- Hessenberg reduction;
- a real and complex Schur foundation as appropriate to the chosen design;
- nonsymmetric eigenvalue and eigenvector workflows;
- generalised `A x = λ B x` problems;
- ordering, scaling, convergence, residual, and failure contracts.

Non-goals:

- polynomial eigenvalue problems;
- large-scale shift-invert infrastructure unless separately designed.

Final public names are not invented from this roadmap; they are resolved in a
focused design record before any public API is added. Completion gate: the
chosen design is fixed and qualified against the dense and sparse references,
with ordering, scaling, convergence, residual, and failure behaviour documented
and tested. See the [dense solver guide](../guides/domains/dense-linear-algebra.md#choose-a-dense-solver)
and [partial eigensystems](../guides/domains/sparse-linear-algebra.md#partial-eigensystems) for the
current supported boundary.

## 2.3.0 — Stiff and implicit ODEs

### 2.3 — Stiff and implicit ODEs

The release adds the specified Alexander two-stage SDIRK2 solver through the
additive `SolveStiffODE` API. It supports analytic, automatic, and
finite-difference Jacobians, component-scaled error control, damped Newton
iterations, work diagnostics, cubic-Hermite dense output, and directional
events. The scope is dense real-double explicit-form ODE systems; mass-matrix
problems, DAEs, PDEs, and sparse/large-scale stiff solves remain outside the
supported boundary. See the [release notes](../releases/2.3.0/release-notes.md),
[qualification record](../releases/2.3.0/qualification.md), and
[modelling guide](../guides/domains/numerical-modelling.md#choose-an-algorithm).

## 2.3.2 — Comparison scope boundaries

Version 2.3.2 made the comparison guide's account of mathlib-fp's current
scope boundaries explicit. It contained no Pascal source or public API changes.
See the [2.3.2 release notes](../releases/2.3.2/release-notes.md).

## 2.4.0 — Sparse Direct II

Version 2.4.0 adds reusable sparse LU symbolic analysis, deterministic
minimum-degree ordering, and pattern reuse while keeping the existing natural
ordering API source-compatible. See the [release notes](../releases/2.4.0/release-notes.md)
and [qualification record](../releases/2.4.0/qualification.md).

## 2.4.0 roadmap scope

Scope:

- fill-reducing ordering;
- symbolic/numeric separation;
- a reusable factor workflow;
- a documented fill and memory model;
- robust sparse direct solving for selected matrix structures.

Non-goals:

- distributed solvers;
- out-of-core solvers;
- GPU-only paths.

Multifrontal or supernodal architecture is not promised unless later design
evidence justifies it. The v2.4.0 implementation adds minimum-degree symbolic
analysis with reusable pattern state, sparse numeric LU, and typed-dense oracle
and residual checks. See the [v2.4.0 release notes](../releases/2.4.0/release-notes.md)
and
[reusable direct factors](../guides/domains/sparse-linear-algebra.md#reusable-direct-factors) for
the current baseline.

## 2.5.1 — Documentation-only maintenance

Version 2.5.1 updates current release links and package metadata, preserves the
2.5.0 site as history, and makes the next five capability gates explicit. It
contains no Pascal source or public API changes. The v2.5.0 API reference and
Linux/Windows technical qualification therefore remain the current technical
baseline; the 2.5.1 documentation and CI checks do not replace that numerical
qualification. See the [2.5.1 release notes](../releases/2.5.1/release-notes.md)
and [validation record](../releases/2.5.1/qualification.md).

## 2.5.0 — Reusable spectral processing capability release

Version 2.5.0 adds reusable double-complex FFT plans and real-double STFT
analysis/synthesis plans in `EngineeringLib.DSP`. Existing STFT, periodogram,
Welch and other spectral estimators remain available. Plans prepare storage
once, analyze a finite signal repeatedly, and reconstruct its complete
original sample range after symmetric spectrum edits. Explicit padding,
window-coverage, normalization, ownership and failure contracts are defined
in the [2.5 specification](../../tasks/spec-2.5.md).

The implementation, independent numerical references, runnable reconstruction
example, allocation/storage gates, API/capability documentation, and
checksummed Linux and Windows clean-archive qualification are complete. The
[qualification record](../releases/2.5.0/qualification.md) and
[performance report](../releases/2.5.0/performance-evidence.md) document the
evidence and timing tradeoffs; no blanket speedup is claimed. Implementation
follows the [plan](../../tasks/plan-2.5.md) and
[checklist](../../tasks/todo-2.5.md).

SIMD/threaded backends, broader filters/wavelets/resampling, new PSD estimators
and unrelated dense/sparse optimization are outside this gate. Performance
remains an evidence-led track across releases.

## Previous release: 2.6.0 — Signal Processing II

Deliver a bounded, stable IIR filtering workflow built around second-order
sections (SOS): Butterworth and Chebyshev Type I low-pass, high-pass, band-pass,
and band-stop designs for real-double signals. The workflow includes explicit
filter-state ownership for streaming application, response evaluation, and
stability/design validation diagnostics.

Version 2.6.0 delivers the bounded SOS design and streaming workflow, with
independent coefficient/response fixtures, edge and invalid-design coverage,
and a runnable example. It does not include FIR design, resampling/polyphase
methods, DCT/DST, wavelets, or accelerated backends. The local Windows
qualification passed; exact-commit and clean-archive platform status is in the
[qualification record](../releases/2.6.0/qualification.md). See also the
[release notes](../releases/2.6.0/release-notes.md).

## Previous release: 2.8.0 — Data Analysis II

Add a focused partial least squares (PLS) regression workflow for centered and
scaled multivariate predictors, with component selection, prediction, and
cross-validation diagnostics. Define behavior for constant columns, rank
deficiency, missing data, and component counts beyond the available rank.
Validate against independent fixtures and demonstrate prediction on a
correlated-variable example.

Non-negative matrix factorization, independent component analysis, canonical
correlation, and incremental/truncated PCA are not part of this gate. They stay
candidate lanes until their contracts and maintenance case are separately
reviewed.

Version 2.8.0 delivers dense real-double PLS1 regression for one continuous
response, predictor scaling, deterministic leakage-free K-fold component
selection, rank/constant/missing-value contracts, original-scale prediction,
independent Decimal references, and the correlated-predictor example. It does
not include multi-response PLS2, imputation, robust fitting, confidence
intervals, or dependency-aware time/group folds. See the
[PLS guide](../guides/domains/machine-learning.md#partial-least-squares-regression),
[release notes](../releases/2.8.0/release-notes.md), and
[qualification report](../releases/2.8.0/qualification.md).

## Previous release: 2.7.0 — Statistics II

Add a real-double generalized linear model baseline for logistic and Poisson
regression using documented logit/log links and iteratively reweighted least
squares. Expose convergence status, iteration and deviance diagnostics,
rank/conditioning failures, and explicit handling of complete separation and
invalid response domains. Include independent reference fixtures, model
diagnostics, examples, and guidance for choosing the model.

Robust regression, survival/reliability analysis, causal inference, and broader
state-space work are outside this milestone. The gate is accurate, explainable
fit results and explicit non-convergence/failure behavior on supported targets.

Version 2.7.0 delivers both canonical families with scaled pivoted-QR IRLS,
prediction, final-information standard errors and explicit failure statuses.
See the [GLM guide](../guides/domains/generalized-linear-models.md),
[release notes](../releases/2.7.0/release-notes.md) and
[qualification record](../releases/2.7.0/qualification.md).

## Previous release: 2.9.0 — Optimization II

Provide a reproducible bounded global-search baseline for scalar objectives,
with explicit bounds, evaluation budgets, deterministic seed/state, stopping
criteria, and best-so-far diagnostics. Include an optional local polishing
phase with separately reported evaluations and termination status. Document
that a heuristic result is not a proof of global optimality and compare against
independent test problems.

Mixed-integer and mixed-integer nonlinear programming, global-optimality
certificates, and unbounded black-box search are excluded. The release gate is
repeatable behavior, bounded resource use, and truthful termination reports.

Version 2.9.0 delivers DE/rand/1/bin with deferred population updates,
finite-box normalization, local seeded or explicit random state, strict global
and polish call budgets, and optional bounded coordinate polishing. See the
[global-search guide](../guides/domains/global-optimization.md),
[release notes](../releases/2.9.0/release-notes.md), and
[qualification record](../releases/2.9.0/qualification.md).

## Planning horizon: 2.10.0–2.20.0

This sequence was reviewed against the 2.9.0 source and capability inventory.
Existing seeded holdout/K-fold helpers, training-only PLS preprocessing,
nonlinear robust losses, SOS filtering, and model adapters remain the baseline;
they are not counted again as new features. No current issue backlog establishes
demand for every proposed extension. Before activating each release, demonstrate
a workflow that benefits from its scope and record its numerical and maintenance
case under the [contribution gate](governance.md#contribution-gate-for-new-domains).

Review priorities after 2.11, 2.14, 2.16, and 2.19. A failed activation gate
defers that scope; it does not justify filler APIs or a release merely to occupy
a version number. Exact public types and algorithms need a per-release spec.
Detailed execution planning is in
[the release plan](../../tasks/plan-2.10-2.20.md) and
[task checklist](../../tasks/todo-2.10-2.20.md).

Every release must preserve existing 2.x calls and documented seeded behavior,
keep a complete portable Pascal implementation, and ship independent references,
edge/failure tests, a runnable workflow, API and guide updates, and normal
supported-platform and clean-archive qualification. Performance claims require
measured time, memory, and accuracy evidence. Reference tools may generate
offline fixtures but must not become runtime dependencies.

### Post-2.14 priority review

The scheduled review after 2.14 compared the remaining plan with the
[comparison page](../guides/topics/comparison.md). That page records four areas
where other Pascal libraries are stronger: SIMD performance, multi-precision
arithmetic, array semantics, and Delphi support. The 2.14.0 source confirms
further breadth gaps: special functions beyond Bessel orders zero and one,
wavelets beyond Haar, no DCT, and no truncated SVD. The previously planned
2.15.0–2.19.0 scopes deepened state-estimation and sample-rate workflows. The
review deferred them pending demonstrated demand. The revised sequence targets
workflows where Free Pascal users currently need another general-purpose
numerical library, consistent with the [product ambition](#product-ambition).

Deliberately not pursued for parity: Delphi compatibility, GPU execution,
neural-network training, correctly rounded elementary functions, and general
N-dimensional arrays. These are existing design boundaries, specialist
domains, or would introduce a competing API layer. Narrow row/column
broadcasting on the existing typed dense matrices may be considered later if a
workflow needs it.

Each release needs a demonstrated workflow, a per-release spec, and the
contribution gate before implementation. Use the roadmap, plan, and checklist
together when revising scope or release order.

### Evidence for commercial comparisons

Compare named workflows that matter to Free Pascal users evaluating commercial
numerical libraries. Start with dense solve, FFT, and large sparse solve workloads.
Record the implementation and version, hardware, compiler flags, input shape,
scalar precision, thread count, and error tolerance. Report elapsed time and
peak working memory with setup and reuse costs stated explicitly. The 2.15.0
parallel results establish scaling against mathlib-fp's own serial kernel. A
commercial performance claim requires a matched measurement.

At the 2.16 checkpoint, review early truncated-PCA feasibility on tall and wide
data at small target ranks. Also use real sparse matrices from the
[SuiteSparse Matrix Collection](https://sparse.tamu.edu/about) to measure factor
fill, peak memory, convergence, and backward error in the existing solvers.
Use the results to decide whether a focused solver improvement, such as reusable
sparse Cholesky for repeated symmetric positive-definite solves, should take
priority over a later scope. These feasibility checks can proceed without
committing to a stable API or a release slot.

## Previous release: 2.10.0 — Shared validation and grouped model selection

Add explicit training/validation row-set pairs, grouped and stratified split
builders, and a PLS overload consuming supplied splits. Reuse the existing
K-fold surface where behavior agrees; preserve its output and the existing PLS
default shuffle. Explicit row sets are necessary because future chronological
training sets cannot be represented as the complement of a validation fold.

- Gate: validate indices, duplicates, disjointness, empty sets, insufficient
  groups, and the documented policy for small classes; group splits never put
  a group in both training and validation within a split.
- Gate: PLS learns preprocessing and component selection from training rows;
  report per-split errors, scored row counts, and aggregation semantics. An
  untouched outer test set is used for the final workflow evaluation.
- Gate: a grouped correlated-predictor example compares existing models on the
  same rows and preserves all default seeded regression fixtures.

No generic estimator framework, automatic hyperparameter search, PLS2, or
combined stratified-group optimizer is included.

Version 2.10.0 delivers explicit, grouped and stratified row sets, supplied-split
PLS selection, and per-split scoring diagnostics. See the
[release notes](../releases/2.10.0/release-notes.md) and
[qualification record](../releases/2.10.0/qualification.md).

## Previous release: 2.11.0 — Chronological model validation

Build expanding-window and fixed-width rolling-window splits on 2.10 row sets.
Expose minimum training size, validation horizon, step, and a gap measured in
rows. Require caller-ordered observations; irregular-time duration windows are
outside the initial contract.

- Gate: every training index precedes validation, the requested gap is honored,
  and invalid/insufficient histories fail explicitly.
- Gate: preprocessing and PLS selection remain within each training window;
  overlapping validation windows have explicit scoring/aggregation rules.
- Gate: a future-observation workflow demonstrates chronological evaluation,
  with hand-enumerated split fixtures and a deterministic replay.

This supplies evaluation tools, not new forecasting estimators or a claim that
a row gap eliminates every source of temporal leakage.

Version 2.11.0 delivers expanding and rolling row windows, explicit horizons,
steps and gaps, and a future-holdout PLS workflow. See the
[release notes](../releases/2.11.0/release-notes.md) and
[qualification record](../releases/2.11.0/qualification.md).

## Previous release: 2.12.0 — GLM offsets and Poisson exposure

Extend existing Bernoulli-logit and Poisson-log fits with known additive linear
predictor offsets; support positive exposure for Poisson models through its
logarithm. Prediction accepts the corresponding new-observation inputs.

- Gate: independent fixtures cover unequal exposure, nonzero offsets, null
  deviance, convergence failures, and prediction; zero offsets/unit exposures
  reproduce the existing behavior within its numerical contract.
- Gate: reject invalid dimensions/nonfinite offsets/nonpositive exposure and
  specify whether simultaneous offset and exposure inputs are allowed.
- Gate: a count-rate example explains expected counts versus rates and shows
  that deployment needs exposure for each new observation.

Weight semantics, regularization, additional families, and robust covariance
are deferred.

## Previous release: 2.13.0 — GLM frequency weights

Add explicitly named nonnegative integer frequency weights to the existing GLM
families, including offset/exposure fits. A weight means row replication, not
inverse variance, survey weighting, or an unspecified importance score.

- Gate: coefficients, deviance, information-based standard errors, and degrees
  of freedom agree with explicitly replicated small datasets.
- Gate: zero-weight rows, zero total weight, effective rank, integer/count
  overflow, and interactions with separation and offsets have explicit tests.
- Gate: a repeated-observation workflow demonstrates reduced stored row count;
  unit weights preserve unweighted results and diagnostics.

Fractional/analytic weights, grouped-binomial response formats, and robust
covariance require separate designs.

## Previous release: 2.14.0 — Prediction model persistence

Extend selected-model interchange with GLM and PLS prediction adapters after
2.12–2.13 settle their contracts. Store the family/link, coefficients, intercept
convention, predictor order/count, required preprocessing, and prediction input
requirements. Distinguish an inference artifact from the full training report.

- Gate: fit/save/reload/predict agrees with in-memory prediction; transformations
  are applied exactly once, including PLS original-scale coefficients.
- Gate: version, scalar encoding, dimensions, integrity, finite values, and
  allocation caps are checked before accepting an artifact; malformed and
  unsupported versions fail explicitly.
- Gate: a separate clean-archive consumer loads models without training data;
  legacy spline/FIR/standardizer/scalar-Kalman fixtures still load.

No arbitrary object graphs, callbacks, executable payloads, or automatic
serialization of every diagnostic/training row.

## Previous release: 2.15.0 — Parallel dense kernels

Add an opt-in, bounded parallel execution path for typed dense matrix
multiplication across all four scalar kinds, building on the existing serial
blocked kernel. The caller chooses the worker count. The default remains one
worker, so existing results and determinism are unchanged unless parallel
execution is requested. Extend to blocked LU/Cholesky factorization or batched
FFT only where the same benchmark evidence shows a measured gain.

- Activation gate: publish representative shapes, compiler flags, and hardware
  where the serial blocked kernel is the measured bottleneck, using the existing
  canonical `PERF` benchmark pipeline.
- Gate: work partitioning preserves each output element's summation order, so
  parallel and serial results agree bitwise; any extended path that cannot
  guarantee this documents its tolerance per scalar kind.
- Gate: small inputs stay on the serial path without thread start-up cost;
  worker counts are bounded and validated; Unix programs without an installed
  thread manager (`cthreads`) fall back to serial execution explicitly, as the
  legacy `IMatrix` multiply already does; calls are safe when the caller also
  uses threads.
- Gate: a large-product workflow reports measured speedup, scaling efficiency,
  peak memory, and accuracy on named shapes; no universal speedup is claimed.

No GPU, distributed, or out-of-core execution; no hidden global configuration
that changes ordinary serial calls; no SIMD intrinsics in this release.

Version 2.15.0 delivers `MultiplyParallelInto` for all four scalar kinds with
`EffectiveMultiplyWorkers` and `DenseThreadingAvailable`. Results are bitwise
identical to `MultiplyBlockedInto`; LU, Cholesky and batched FFT were not
extended because only the multiplication kernel was measured. See the
[release notes](../releases/2.15.0/release-notes.md) and
[qualification record](../releases/2.15.0/qualification.md).

## Previous release: 2.16.0 — Special Functions III

Extend MathBase with real-double digamma and polygamma, the Riemann zeta
function (with Hurwitz zeta only if the polygamma design needs it), both real
branches of Lambert W, integer-order Bessel J/Y and modified I/K built on the
existing orders zero and one, and Airy Ai/Bi with derivatives. Each family
documents its domain, accuracy budget, and convergence limits in the same style
as the 2.1 Special Functions II scope.

- Gate: offline high-precision reference fixtures, generated in the same way as
  the existing Bessel and elliptic generators in `tools/`, cover each family's
  domain, including poles, branch points, overflow/underflow boundaries, and
  large-argument asymptotic regions.
- Gate: integer-order Bessel recurrences run in their numerically stable
  direction with documented order and argument limits; Lambert W branch
  selection and the −1/e branch point are explicit.
- Gate: measure error budgets by input region, using absolute error near zeros
  and a suitable relative or ULP bound elsewhere. Document out-of-domain
  results consistently with existing MathBase functions.

Start with the function family needed by the demonstrated workflow. Split the
release scope if the remaining families need substantially more qualification.

Complex arguments, fractional-order Bessel functions, and analytic continuation
remain outside this release.

Version 2.16.0 implements the bounded real-double scope. See the
[release notes](../releases/2.16.0/release-notes.md) and
[qualification record](../releases/2.16.0/qualification.md).

## Previous release: 2.17.0 — Exact big integers and rationals

Version 2.17.0 adds bounded variable-width signed integers and exact rationals
in `MathBase.ExactArithmetic`. It provides arithmetic,
comparison, documented integer division/remainder conventions, GCD,
exponentiation by non-negative integers, decimal and hexadecimal parsing and
formatting, and checked conversions. Specify when conversion to `Int64` is
exact, how finite `Double` inputs map to exact values, and how results that
cannot be represented as `Double` are rounded or rejected. Rationals are
always reduced with a positive denominator. Exact factorial and binomial
helpers serve combinatorics workflows.

- Activation gate: demonstrate a workflow that fails with current fixed-width
  types, such as exact large binomials or exact rational elimination, and pass
  the contribution gate as a new domain.
- Gate: offline fixtures from an independent exact implementation, such as
  Python integers and fractions, cover sign combinations, carries, zero, powers
  of the limb base, and very large operands; division identities hold exactly.
- Gate: operand sizes and parse lengths have explicit limits; memory growth and
  algorithm complexity, including any fast-multiplication threshold, are
  documented.

Arbitrary-precision or decimal floating point, modular or cryptographic
arithmetic, and constant-time guarantees are not included.

The [2.17.0 specification](../../tasks/spec-2.17.md) records the fixed-width
reproduction. The [resource measurements](../releases/2.17.0/exact-arithmetic-limits.md)
record the selected 131,072-bit magnitude cap and native Windows measurements.
The [release checklist](../../tasks/todo-2.17.md) tracks qualification.

## Previous release: 2.18.0 — Wavelets and DCT

Version 2.18.0 adds multi-level discrete wavelet transforms with reconstruction within a
documented floating-point tolerance for a small, fixed set of orthogonal
Daubechies filters alongside the existing Haar transform. It provides DCT-II/DCT-III
with an orthonormal scaling option on the reusable spectral plans.

- Gate: filter coefficients match published tables; forward/inverse round
  trips reconstruct within published tolerances for the supported lengths under
  one documented boundary-extension mode.
- Gate: DCT outputs match a direct O(n²) oracle and offline reference fixtures;
  DCT-III inverts DCT-II under the documented scaling.
- Gate: a denoising or compression workflow shows coefficient thresholding and
  reconstruction error on named data.

Wavelet packets, continuous wavelet transforms, biorthogonal families, and DST
remain outside this release.

See the [release notes](../releases/2.18.0/release-notes.md) and [qualification record](../releases/2.18.0/qualification.md).

## Previous release: 2.19.0 — Opt-in SSE2 Double multiplication

The [activation study](../../benchmarks/simd-2.19.md) met both speed
thresholds on Windows and Linux x86-64. Version 2.19.0 accelerates
contiguous Double products with default tiling. It preserves increasing
inner-index order, compensated summation and the portable oracle.
CPU checks and layout checks select the Pascal fallback. Other scalar
kinds and default builds keep their existing implementation.

See the [release notes](../releases/2.19.0/release-notes.md) and
[qualification record](../releases/2.19.0/qualification.md).
AVX2, FMA, ARM assembly, auto-tuning and external BLAS remain outside scope.

## Previous release: 2.20.0 — Truncated PCA

[Version 2.20.0](../releases/2.20.0/release-notes.md) adds an opt-in fit
and transform for dense Double matrices. [Example 56](../../examples/56_truncated_pca.pas)
fits on training observations and reconstructs a separate sensor batch.
Existing PCA calls keep their full decomposition.

All three [primary workloads](../../benchmarks/truncated-pca-2.20.md#integrated-library-results)
passed the time and heap criteria on Win64 and Linux x86-64.
The [numerical checks](../releases/2.20.0/numerical-evidence-provenance.md)
cover repeated directions, rank loss and exhaustion. See the
[qualification record](../releases/2.20.0/qualification.md) for platform coverage.

Sparse/matrix-free inputs, incremental PCA, GPU paths, and automatic solver
dispatch remain deferred.

## Previous release: 2.21.0 — Masked Kalman filtering

[Version 2.21.0](../releases/2.21.0/release-notes.md) extends the dense
multivariate filter. The [implementation checklist](../../tasks/todo-2.21.md)
links the [API contract](../../tasks/spec-2.21.md#public-api), [measurements](../../benchmarks/masked-kalman-2.21.md) and [qualification](../releases/2.21.0/qualification.md).

### Kalman filtering with missing observations

`UpdateMasked` corrects the current state using the selected observation rows
and their joint measurement covariance. With no readings it leaves the state
unchanged. `ProcessMasked` predicts before every row, including outages.

[Example 57](../../examples/57_sensor_dropout.pas) follows two missing
rows through recovery. The public tests cover all eight masks for three
channels, exact complete-data parity and rollback on a failed batch.
Imputation, nonlinear filters, controls and parameter fitting remain open.

## Previous release: 2.22.0 — Fixed-interval Kalman smoothing

[Version 2.22.0](../releases/2.22.0/release-notes.md) builds on the 2.21
sensor-dropout workflow. Once readings resume, later measurements can
refine position and velocity estimates during the outage. See the
[API contract](../../tasks/spec-2.22.md#public-api),
[implementation checklist](../../tasks/todo-2.22.md) and
[qualification status](../releases/2.22.0/qualification.md).

### Fixed-interval state smoothing

Use `Smooth` for complete observations or `SmoothMasked` for explicit
masks. Both queries leave the live filter unchanged. Call
`SmoothingHistoryBytes` to estimate the numeric history before allocation.
The Rauch–Tung–Striebel backward pass uses Cholesky solves and rejects
a singular predicted covariance when a solve requires it.

[Example 58](../../examples/58_historical_trajectory.pas) compares
forecasting, filtering and smoothing through an outage. The last smoothed
state agrees with the filtered state. EM estimation, nonlinear smoothing
and fixed-lag streaming remain outside this scope.

## Previous release: 2.23.0 — Rational polyphase resampling

Convert a 48 kHz recording to 32 kHz
without losing the sampling phase at block boundaries. The
[baseline experiment](../../tasks/plan-2.23.md#what-happens-with-2220)
shows how a 20 kHz tone folds into the retained band. The
[prototype](../../benchmarks/resampling-2.23.md) reused the existing
windowed FIR designer and matched the independent reference on Linux,
Win64 and Win32.

[Example 59](../../examples/59_polyphase_resampling.pas) uses the
[batch and streaming API](../guides/domains/engineering.md#filtered-sample-rate-conversion)
with explicit delay and final flush. The existing interpolation helpers
retain their endpoint behavior. The [checklist](../../tasks/todo-2.23.md)
tracks performance, fault detection and release qualification.
See the [release notes](../releases/2.23.0/release-notes.md) and
[qualification evidence](../releases/2.23.0/qualification.md).

## Previous release: 2.24.0 — Streaming DSP checkpoints

The [release plan](../../tasks/plan-2.24.md) covers saving and restoring
a streaming SOS filter and a rational resampler between blocks. In the
[2.23.0 restart experiment](../../tasks/plan-2.24.md#restart-baseline-on-2230),
a fresh converter returned the expected 3,233 samples but changed the
signal and moved one tail sample into the pre-flush count at the
2,402-input split.

The [Phase 1 prototype](../../benchmarks/checkpoints-2.24.md) resumed
both stages bit for bit in a second process on the same build. All six
directions of exchange between Linux x86-64, Win64 and Win32 passed.
The 2/3 converter and two-section filter used 586 bytes together at
both recording lengths.

[Example 60](../../examples/60_streaming_dsp_checkpoints.pas) exercises
the integrated [checkpoint adapters](../guides/domains/interchange.md#streaming-dsp-checkpoints).
The [engineering results](../../benchmarks/checkpoints-2.24.md#phase-3-engineering-evidence)
show exact local restart, bounded storage and a maximum scaled error
of 1.234e−15 across targets. See the [release notes](../releases/2.24.0/release-notes.md)
and [qualification evidence](../releases/2.24.0/qualification.md).

## Previous release: 2.25.0 — FIR design and response in hertz

The [development plan](../../tasks/plan-2.25.md) addresses a cutoff-unit
ambiguity. [Example 61](../../examples/61_fir_response.pas) designs a
low-pass filter with an exact delay, measures two tones and verifies
the streaming tail. See the [API contract](../../tasks/spec-2.25.md),
[measurements](../../benchmarks/fir-2.25.md) and
[qualification results](../releases/2.25.0/qualification.md).

## Previous release: 2.26.0 — Multidimensional arrays and broadcasting

The [sensor calibration workflow](../../tasks/plan-2.26.md) revisits the
earlier deferral of general arrays. Apply channel offsets and gains across
samples and trials with the [Double array contract](../../tasks/spec-2.26.md).
Matrix kernels and their shape checks are unchanged. See the
[qualification results](../releases/2.26.0/qualification.md).

## Previous release: 2.27.0 — Single-axis array reductions

The [centering workflow](../../tasks/plan-2.27.md) centers each channel
within a trial after calibration. The [feasibility study](../../benchmarks/array-reductions-2.27.md)
tests one-axis reductions and retaining a singleton axis for broadcasting.
[Example 63](../../examples/63_center_trials.pas) uses the
[single-axis API](../../tasks/spec-2.27.md) to keep per-trial means
aligned with the readings. See the [engineering results](../../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence)
and [qualification evidence](../releases/2.27.0/qualification.md).

## Previous release: 2.28.0 — Axis permutation

[Example 64](../../examples/64_reorder_trials.pas) converts recordings
from [channel, sample, trial] to [trial, sample, channel]. The
[implementation](../../tasks/spec-2.28.md) uses at most one new value
buffer. See the [measurements](../../benchmarks/axis-permutation-2.28.md)
and [qualification](../releases/2.28.0/qualification.md).

## Previous release: 2.29.0 — Multi-axis statistics

[Example 65](../../examples/65_channel_statistics.pas) estimates a mean
and spread per channel across trials and samples. The [API](../../tasks/spec-2.29.md)
retains the existing one-axis calls. See the
[engineering results](../../benchmarks/multi-axis-2.29.md#engineering-results)
and [qualification](../releases/2.29.0/qualification.md).

## Previous release: 2.29.1 — Small upper tails

The [patch](../releases/2.29.1/release-notes.md) preserves representable
gamma and chi-squared upper tails with the existing 2.29.0 API. For a
statistic of 100 and two degrees of freedom, the p-value is about
1.93 × 10⁻²². See [Example 7](../../examples/07_probability.pas) and
[qualification on Linux, Win64 and Win32](../releases/2.29.1/qualification.md).

## Previous release: 2.30.0 — Log probabilities

The [post-2.29 review](#post-229-priority-review) identified a reporting
failure. The 2.29.1 correction recovered representable probabilities.
[Version 2.30.0](../releases/2.30.0/release-notes.md) reports the
two remaining examples as −800 and −1000 using the original statistic and
degrees of freedom. Follow the [qualification checklist](../../tasks/todo-2.30.md)
and [numerical contract](../../tasks/spec-2.30.md). The [vector study](../../benchmarks/vector-2.30.md)
runs separately and introduces no production vector changes.

## Priorities for 2.30 through 3.0

Aim to make a Free Pascal team productive on workloads for which it would
consider [MtxVec Core](../guides/topics/comparison.md#evaluating-mtxvec-core).
Preserve MIT licensing, the portable Pascal implementation, offline
documentation and zero mandatory third-party runtime dependencies.
An accelerated implementation must earn its place on a complete workflow
with the same accuracy, error handling and ownership guarantees.

Two workstreams share one release process. The numerical workstream takes
a demonstrated failure through an independent reference, public contract,
example and clean-archive qualification. The performance workstream
finds expensive operations and copies, records a baseline, then tests
alternatives before changing production code. Each review publishes the
results, including failed experiments, and revisits the next priority.
A correctness issue can take precedence over any row.

| Planning window | Proposed outcome | Evidence required before adoption |
| --- | --- | --- |
| 2.30 | Report extreme p-values and establish vector baselines | Independent log tails, ordinary regression grid, allocation and timing records |
| 2.31 | Calibrate a channel and transform power readings with reusable real vectors | [Vector contract](../../tasks/spec-2.31.md), alias and failure tests, three-process timing on both 64-bit hosts |
| 2.32 | Process a strided channel without copying a recording | Compare direct access and copying on matched recordings. Prove lifetime safety, overlap rules and a lower peak heap cost |
| 2.33 | Evaluate AVX2 for a measured hot loop | Compare portable, existing SSE2 where applicable and AVX2 on supported hardware. Test CPU and OS dispatch and forced fallback |
| 2.34 | Reuse workers across many independent operations | Measure startup, crossover and throughput with 1, 2, 4 and 8 workers. Verify deterministic results, cancellation and exception cleanup |
| 2.35 | Solve repeated systems efficiently | Separate factorization and repeated solves. Check scaled residuals, condition sensitivity and rectangular product timings |
| 2.36 | Complete a complex spectrum-to-matrix workflow | Exercise conjugation, branch cuts, signed zeros and real/complex conversion against independent fixtures |
| 2.37 | Design and run a streaming filter to a measured specification | Verify ripple, attenuation, delay, restart equivalence and steady-state throughput against the current filter and FFT plans |
| 2.38 | Solve a sparse problem beyond the dense memory budget | Name the matrix and spectral target, then measure residuals, fill, memory and nonconvergence before selecting a solver |
| 2.39 | Reduce the time from download to a correct result | Compile equivalent Pascal recipes, document units and ownership, measure temporaries, rehearse migration and clean Lazarus installation |
| 3.0 review | Decide whether an incompatible change is warranted | [Migration gate](#unassigned-major-gate-300-compatibility-and-integrated-workflows), workflow evidence and a public review of remaining gaps |

The 2.36–2.39 studies are proposals. Reorder or split them as evidence
changes. Continue compatible 2.x releases if a major change has no
justification. GPU execution and a visualization companion remain outside
the core schedule. No release date or broad performance claim follows
from this table.

### How to measure progress

Use the [comparison protocol](../../benchmarks/competitive.md). Record
correctness, wall time, extra live bytes, allocation count, worker count
and time to a first result separately. The proposed long-term target is
at most twice the selected reference time on at least 80% of a frozen
workload panel and at most 1.25 times on designated flagship cases.
Evaluate each host, precision and reference separately. Require zero
steady-state allocations for operations documented as allocation-free.
Investigate repeatable same-host regressions over 5%. These are objectives
for a future review. The current MtxVec comparison has no timing results.

## Previous release: 2.31.0 — Reusable real vectors

The [2.30 baseline](../../benchmarks/vector-2.30.md#decision) identified
input validation as a large part of calibration time. The
[2.31 feasibility study](../../benchmarks/vector-2.31.md) compares separate
and paired scans, including a subnormal at the end of a channel. It also
tests reusable log, exponential, square-root and bounded sine transforms.
The release adds [checked real transforms](../guides/domains/algebra.md#transform-real-vectors).
[Example 66](../../examples/66_vector_transforms.pas) preserves the last
good report when a sensor reads zero. See the [API contract](../../tasks/spec-2.31.md)
for storage and failure behavior and the [qualification report](../releases/2.31.0/qualification.md)
for accuracy and performance evidence.

## Previous release: 2.32.0 — Strided channel views

[Example 67](../../examples/67_strided_channels.pas) reads a single sensor
without copying the channel. The [study](../../benchmarks/channel-2.32.md)
compares direct access and gathering once for repeated passes.
See the [ownership and overlap contract](../../tasks/spec-2.32.md)
and [qualification report](../releases/2.32.0/qualification.md).

## Previous release: 2.33.0 — Opt-in AVX2 products

[Four-column Double products](../guides/domains/portable-performance.md#opt-in-avx2-double-multiplication)
retain compensation and fall back to SSE2 or Pascal. See
[qualified builds](../releases/2.33.0/qualification.md) and
[public call timings](../../benchmarks/avx2-integrated-2.33.md).

## Previous published stable release: 2.34.0 — Reusable Double workers

[Caller-owned teams](../guides/domains/portable-performance.md#reuse-workers-for-double-products)
reuse helpers for repeated Double products. [Batch timings](../../benchmarks/worker-batches-2.34.md)
include setup and shutdown. Worker reuse remains opt-in.

## Release candidate target: 2.35.0 — Repeated linear solves

[LU and Cholesky solves](../guides/domains/dense-linear-algebra.md#solve-repeated-systems)
use contiguous Double storage during substitution on Linux x86-64 and
Win64. See [timings and accuracy](../../benchmarks/repeated-solves-2.35.md),
[Example 69](../../examples/69_repeated_solves.pas) and the
[milestone checklist](../../tasks/todo-2.35.md).

## Next release: 2.36.0 — Complex spectra and matrices

Test a spectrum-to-matrix workflow against independent fixtures. Check
conjugation, branch cuts, signed zeros and real/complex conversion before
choosing any API changes.

## Post-2.29 priority review

The 2026-12-31 review used [v2.29.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.29.0)
as the baseline. GitHub showed no open issues, pull requests or milestones.
The ranking follows the [project priorities](#what-preferred-means-for-this-project)
and the [documented tasks](../guides/tasks.md). It measures the effect on
those tasks, without assuming how many users need each one.

#### A p-value that disappears

Pass the rows `[50, 25, 0]` and `[0, 25, 50]` as a `TCountMatrix` to
[`TInferenceKit.ChiSquareContingency`](../guides/domains/statistics.md#test-selection).
Each expected count is 25. Four cells contribute 25 each to the statistic,
giving χ² = 100 with two degrees of freedom. For this distribution the
upper tail is exactly `exp(-χ²/2)`. Multiplying every count by the same
positive integer scales χ² by that factor and leaves the degrees of freedom
unchanged.

| Count multiplier | χ² | 2.29.0 p-value | Mathematical upper tail | Natural log |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 100 | 0 | 1.9287498479639178 × 10⁻²² | −50 |
| 16 | 1,600 | 0 | exp(−800) | −800 |
| 20 | 2,000 | 0 | exp(−1000) | −1000 |

Both checked (`-Cr -Co -Ci -Sa -gl`) and optimized (`-O3`) FPC 3.2.2
builds on Linux x86-64 gave these results with default rounding.
`ChiSquaredSurvival(100, 2)` and `GammaSurvival(50, 1, 1)` also returned
zero. `ExponentialSurvival(50, 1)` agreed with the first row's analytical
value, evaluated independently using 60-digit decimal arithmetic.
See the [patch qualification](../releases/2.29.1/qualification.md) for Windows checks.

The first row exposed a 2.29.0 defect. Both survival functions subtracted a
[rounded lower tail](../../src/ProbabilityLib.Distributions.pas) from one.
The CDF can correctly round to one while the upper tail still fits in
`Double`. A test of `CDF + Survival = 1` alone misses this error.
The last two probabilities are smaller than the smallest positive
binary64 subnormal. Even after the correction, taking the logarithm of
the returned probability cannot recover either log value.

#### Priorities and alternatives

The [maintenance view](health.md) identifies gaps across domains.
The [library comparison](../guides/topics/comparison.md) identifies
alternatives for users. Its descriptions of other packages establish
scope only. This review made no cross-library accuracy or speed measurements.

| Priority | Candidate | Decision and evidence that would change it |
| --- | --- | --- |
| 1 | Correctness and portability | Completed in 2.29.1. Keep the small-tail and contingency-table regression checks on supported targets. |
| 2 | Statistical inference | Test direct log upper tails for gamma and chi-squared distributions. The last two rows give a concrete reporting task that ordinary probabilities cannot complete. Include nonintegral gamma shapes so the study goes beyond the two-degree shortcut. |
| 3 | First-use guidance | [Example 7](../../examples/07_probability.pas) now prints the upper tail in scientific notation. Check the instructions from a clean download before considering a new convenience unit. |
| 4 | Linear algebra and solvers | mrMath offers dense decompositions. Our compact SVD and largest-magnitude partial eigensolvers leave other spectral targets open. Revisit a targeted solver with a real matrix, required eigenpairs, residual tolerance and a memory budget the existing paths exceed. |
| 5 | Optimization and scientific computing | DMath and LMath cover optimization and differential equations. Our [dense constraints](../guides/domains/optimization.md#constrained-optimization) and dense stiff ODE solver have scale limits. Require a constrained model or stiff system with a reference solution and a measured failure of the dense path. |
| 6 | Array coverage and performance | numerik offers slicing and broadcasting. Releases 2.26–2.29 already cover calibration through channel statistics. Require a recording that needs joint extrema or exceeds the copy budget before adding more array operations. Recheck the timing evidence below before changing a kernel. |

For the [one-axis Linux mean](../../benchmarks/multi-axis-2.29.md#existing-one-axis-calls)
on axis zero, the median rose from 14.98 to 16.59 ms with overlapping
ranges. The [Windows FFT follow-up](https://github.com/ikelaiah/mathlib-fp/actions/runs/52976117322)
passed five repeats after one advisory flag. Retain both workloads for
monitoring. Neither measurement establishes a persistent regression.

#### Decision criteria

- **Patch.** Keep existing signatures, rounding, parameter checks and
  convergence errors. Test the table, ordinary values and points on both
  sides of the incomplete-gamma algorithm switch. Check small nonzero
  probabilities against independent references with relative error bounds
  and require positivity where representable. Include a regression test
  that fails on 2.29.0 and publish results per supported target.
- **Minor feasibility.** Evaluate a direct log result against the
  [regularized upper incomplete gamma function](https://dlmf.nist.gov/8.2)
  using independent high-precision fixtures. Require finite, ordered
  results for −800 and −1000, absolute log-error bounds, and agreement
  with the corrected ordinary tail where both are accurate. Include the
  workflow of reporting log p-values from the existing statistic and
  degrees of freedom. Preserve the inference record and the portable
  Pascal runtime.
- **Scope decision.** Advance only if this works across supported targets
  with a documented accuracy range and failure behavior. Otherwise
  reopen minor selection. Apply the
  [contribution gate](governance.md#contribution-gate-for-new-domains)
  before implementation. Public names, other distributions, inverse tails
  and survival analysis remain outside this review.

## Deferred workflow scopes

The post-2.14 review identified these workflows. Version 2.23.0 used
the existing FIR designer for [rational resampling](../releases/2.23.0/release-notes.md).
Version 2.25.0 adds a hertz-based FIR interface. Streaming persistence is
included in 2.24.0.

### Windowed low-pass FIR design

The 2.23.0 implementation uses `TSignalKit.DesignFIRLowPass` for the conversion
workflow. Bound the tap count, convert the cutoff to cycles per intermediate
sample and select the Hamming window explicitly. Check DC normalization
before applying the interpolation gain.

- Gate: coefficient symmetry, unit DC gain, frequency normalization, and
  delay of (tap count - 1)/2 samples have independent analytical fixtures.
- Gate: measured passband/stopband response accompanies each example; cutoff
  and window parameters are not advertised as unverified attenuation guarantees.
- Gate: batch and existing streaming FIR execution agree across chunk sizes;
  invalid geometry and excessive tap counts are rejected with bounded storage.

Equiripple, automatic minimum-order design, high/band-pass families, and
fractional delay remain outside this first slice.

### Rational polyphase resampling

[Version 2.23.0](../../tasks/spec-2.23.md) delivered the real Double
converter with a fixed windowed anti-alias filter. Retain the following
checks when adding persistence.

- Gate: compare against a slow direct upsample/filter/downsample oracle with
  matching delay and boundary conventions; cover impulses, DC, tones, aliases,
  unity ratio, and non-coprime factors.
- Gate: batch output equals arbitrary streaming chunk partitions after the
  documented flush; retained state is independent of total stream length.
- Gate: output-count arithmetic, ratios, filter length, and allocation have
  explicit limits; a sample-rate conversion example reports delay and measured
  alias rejection rather than claiming zero-phase live processing.

No asynchronous clock recovery, arbitrary time warping, or multichannel
scheduling framework.

### Streaming DSP persistence

The [2.24.0 contract](../../tasks/spec-2.24.md) covers SOS coefficients,
delays and resampler configuration, history, phase and flush state.
[ADR 0005](../decisions/0005-streaming-dsp-checkpoints.md) defines
the payloads and bounds in the existing envelope.

- Gate: uninterrupted processing matches save/reload/continue at arbitrary
  chunk boundaries on the same qualified execution profile.
- Gate: distinguish reset configuration from live state; validate dimensions,
  finite coefficients/state, stability requirements, ratios, and allocation
  limits; reject corrupted and incompatible formats.
- Gate: a restartable acquisition example resumes in a separate process;
  cross-platform artifacts have explicit numerical tolerances and do not claim
  bitwise identity across compilers or architectures.

No active thread, file handle, callback, or arbitrary processing-graph snapshot.

## Unassigned major gate: 3.0.0 — Compatibility and integrated workflows

Review the public API and the [2.30–2.39 studies](#priorities-for-230-through-30), resolve only
previously announced breaking changes whose migration runway is complete, and
publish a tested 2.x-to-3.0 migration guide with compatibility adapters where
practical. Qualify representative workflows that cross signal processing,
statistical modelling, data analysis, and optimization; audit naming,
ownership, errors, diagnostics, examples, and distribution as one coherent
surface.

The major number alone is not a reason to break source compatibility. If no
approved incompatible change remains after its documented minor-release
runway, continue the compatible 2.x sequence and keep 3.0.0 unassigned until
a genuine migration is justified. Integrated workflow qualification applies to
every minor release rather than waiting for a major. Release readiness requires
the normal independent references, documentation, and supported-platform
qualification.

### Performance acceleration track

Parallel and SIMD work remains evidence-driven. Opt-in threaded dense
multiplication shipped in 2.15.0. Version 2.19.0 adds opt-in SSE2
for Double products. All acceleration work follows these rules:

- the complete portable Pascal implementation remains the reference and oracle;
- optimise only benchmarked bottlenecks;
- optional in-tree x86/ARM-specific paths may be considered;
- accelerated paths require cross-path correctness tests;
- determinism differences must be explicit;
- small workloads must not pay unnecessary dispatch or thread overhead;
- no vendor BLAS/LAPACK library may become the only implementation;
- GPU support remains outside the current committed roadmap.

SIMD is not promised merely to compete on benchmark numbers; it earns its place
through measured, reproducible benefit over the portable baseline.

### Candidate capability lanes

The following lanes are **not release promises**. Each states likely direction
and the conditions under which it could be activated for design and maintenance
review; lanes may be reordered or rejected.

#### Signal Processing II

- FIR/IIR design with practical Butterworth and Chebyshev families;
- DCT/DST;
- additional spectral workflows beyond the existing STFT/PSD APIs and the
  committed 2.5 reusable analysis/reconstruction scope;
- resampling and polyphase methods;
- broader practical wavelet support.

Activation requires clear API boundaries, reference evidence, and demonstrated
workflow value. Daubechies wavelets and DCT-II/III shipped in 2.18.0.
Version 2.23.0 uses the existing FIR designer for resampling.

#### Statistics II

- generalised linear models;
- robust regression and covariance;
- survival and reliability analysis;
- stronger state-space/time-series diagnostics where foundations permit.

Causal-inference tooling is not implied.

#### Data Analysis II

- NMF;
- ICA;
- PLS/CCA;
- incremental PCA. [Version 2.20.0](../releases/2.20.0/release-notes.md) covers dense truncated PCA.
- additional dimensionality-reduction techniques only where numerical and
  maintenance gates are clear.

Fashionable algorithms are not roadmapped merely to match another library's
list.

#### Global and discrete optimisation

- a reproducible global-optimisation baseline;
- better bound-constrained finishing and polishing;
- stronger diagnostic and scaling infrastructure.

MILP is conditional research work, not a promised public capability. Before
MILP can enter a committed milestone it requires a dedicated design covering
branch-and-bound, bounds, termination, tolerances, reproducibility, incumbent
handling, test and reference strategy, and maintenance cost. MINLP remains
outside the committed roadmap unless it later receives its own dedicated
maturity gates.

#### Persistence and interchange II

- additional stable fitted-model persistence where actual workflows need it;
- decomposition and state persistence only when ownership and versioning
  semantics are clear;
- compatibility and corruption-handling contracts.

Arbitrary object-graph serialisation is not promised.

#### Beginner convenience units

After 2.0, evaluate whether optional per-domain beginner convenience units
would materially reduce first-use friction. They are **not currently approved
public API**. A convenience unit may enter a future minor release only if:

- a complete-program usability review shows a genuine improvement;
- it does not create another competing naming layer;
- dependencies remain bounded;
- the unit has a design record;
- examples demonstrate reduced complexity.

#### Console demo browser

A future console application that walks through the domains from a simple
menu and points the user toward the corresponding documentation and runnable
examples. It must remain an educational example, not another API framework.

#### Optional TAChart visualisation demo

A future, separately packaged, demo-only visualisation project that shows
selected numerical outputs graphically, for example through Lazarus TAChart.
It must remain optional, add no dependency to the numerical core, impose no
GUI requirement on normal mathlib-fp use, and carry no implication that
charting becomes a numerical-library domain.

## Performance direction

The baseline stays pure Pascal and portable. Performance work proceeds from
algorithm choice and data layout to cache blocking, allocation reduction,
threading, and finally optional compile-time CPU-specific kernels written as
part of this source tree.

A fast path must preserve the portable path's tested semantics. Benchmarks must
include setup and allocation rules, compiler flags, input shapes, tolerances,
and hardware information so that results are reproducible. Small inputs should
not pay avoidable threading or abstraction overhead, and large inputs should be
able to reuse storage and scale across cores where the algorithm permits it.

Performance claims must name the workload and reference point. Release
qualification should track throughput, latency, peak working memory,
allocations, scaling efficiency, and accuracy together; improving one by
silently weakening another is a regression. Parallel defaults must be bounded,
configurable, and safe when the caller also uses threads.

Callers must never need an external DLL to obtain a complete library.
