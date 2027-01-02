#!/usr/bin/env python3
"""Run the release gates from an extracted, network-independent source tree."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import platform
import re
import shutil
import socket
import subprocess
import sys
import tarfile
import time
import zipfile
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent


def executable_path(directory: Path, stem: str) -> Path:
    return directory / (stem + (".exe" if os.name == "nt" else ""))


class Qualification:
    def __init__(self, work: Path, result_path: Path) -> None:
        self.work = work
        self.result_path = result_path
        self.logs = work / "logs"
        self.logs.mkdir(parents=True, exist_ok=True)
        self.results: list[dict[str, object]] = []
        self.context: dict[str, object] = {}

    def write_results(self, release: str, compiler: str) -> None:
        self.result_path.parent.mkdir(parents=True, exist_ok=True)
        self.result_path.write_text(
            json.dumps(
                {
                    "schema_version": 1,
                    "release": release,
                    "platform": platform.platform(),
                    "python": platform.python_version(),
                    "compiler": compiler,
                    "qualification_context": self.context,
                    "gates": self.results,
                },
                indent=2,
            ) + "\n",
            encoding="utf-8",
        )

    def run(
        self, name: str, command: list[str], timeout: int = 600,
        cwd: Path = ROOT, env: dict[str, str] | None = None,
    ) -> str:
        started = time.monotonic()
        environment = os.environ.copy()
        if env:
            environment.update(env)
        completed = subprocess.run(
            command,
            cwd=cwd,
            env=environment,
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout,
            check=False,
        )
        elapsed = round(time.monotonic() - started, 3)
        log_name = name.replace("/", "-").replace(" ", "-") + ".log"
        log_path = self.logs / log_name
        log_path.write_text(completed.stdout, encoding="utf-8")
        self.results.append(
            {
                "name": name,
                "status": "passed" if completed.returncode == 0 else "failed",
                "seconds": elapsed,
                "log": log_path.relative_to(self.work).as_posix(),
            }
        )
        if completed.returncode != 0:
            raise RuntimeError(
                f"{name} failed with exit code {completed.returncode}\n"
                f"{completed.stdout}"
            )
        return completed.stdout


def verify_test_output(name: str, output: str) -> None:
    required = ("Number of run tests:", "Number of errors:    0", "Number of failures:  0")
    missing = [item for item in required if item not in output]
    if missing:
        raise RuntimeError(f"{name}: test summary is missing {missing}")


def output_tail(output: str, limit: int = 12000) -> str:
    if len(output) <= limit:
        return output
    return "[... earlier output omitted ...]\n" + output[-limit:]


def verify_archive_checksum(archive: Path, checksum: Path) -> str:
    try:
        fields = checksum.read_text(encoding="ascii").strip().split()
    except OSError as exc:
        raise RuntimeError(f"cannot read archive checksum {checksum}: {exc}") from exc
    if len(fields) != 2 or not re.fullmatch(r"[0-9a-fA-F]{64}", fields[0]):
        raise RuntimeError(f"invalid SHA-256 checksum file {checksum}")
    if Path(fields[1].lstrip("*")).name != archive.name:
        raise RuntimeError(
            f"checksum names {fields[1]!r}, expected archive {archive.name!r}"
        )
    actual = hashlib.sha256(archive.read_bytes()).hexdigest()
    if actual.lower() != fields[0].lower():
        raise RuntimeError(
            f"archive checksum mismatch: expected {fields[0].lower()}, found {actual}"
        )
    return actual


def verify_network_isolated() -> None:
    """Fail when a new outbound TCP connection is possible in offline mode."""
    connection = None
    try:
        connection = socket.create_connection(("1.1.1.1", 443), timeout=2.0)
    except OSError:
        return
    finally:
        if connection is not None:
            connection.close()
    raise RuntimeError(
        "outbound network is reachable during network-isolated qualification"
    )


def _safe_archive_files(archive: Path) -> set[str]:
    if zipfile.is_zipfile(archive):
        with zipfile.ZipFile(archive) as bundle:
            names = [item.filename for item in bundle.infolist() if not item.is_dir()]
    elif tarfile.is_tarfile(archive):
        with tarfile.open(archive, "r:*") as bundle:
            names = [item.name for item in bundle.getmembers() if item.isfile()]
    else:
        raise RuntimeError(f"unsupported source archive format: {archive}")
    normalized: set[str] = set()
    for raw_name in names:
        name = raw_name.replace("\\", "/")
        parts = Path(name).parts
        if name.startswith("/") or ".." in parts or not name:
            raise RuntimeError(f"unsafe archive member {raw_name!r}")
        normalized.add(name)
    return normalized


def verify_clean_source_archive(
    root: Path, archive: Path, checksum: Path
) -> dict[str, object]:
    """Verify a source archive and its already-extracted clean tree."""
    digest = verify_archive_checksum(archive, checksum)
    archive_files = _safe_archive_files(archive)
    required_files = {"README.md", "LICENSE.md", "RELEASING.md"}
    missing_files = sorted(required_files - archive_files)
    required_prefixes = ("src/", "docs/", "examples/", "tests/", "tools/", "packages/")
    missing_prefixes = [
        prefix for prefix in required_prefixes
        if not any(name.startswith(prefix) for name in archive_files)
    ]
    if missing_files or missing_prefixes:
        raise RuntimeError(
            f"source archive is incomplete: files={missing_files}, prefixes={missing_prefixes}"
        )
    if (root / ".git").exists():
        raise RuntimeError("clean source tree contains repository-local .git state")
    forbidden_suffixes = {
        ".a", ".compiled", ".dll", ".dylib", ".exe", ".o", ".obj", ".or",
        ".pdb", ".ppu", ".pyc", ".res", ".so",
    }
    compiler_outputs = sorted(
        name for name in archive_files if Path(name).suffix.lower() in forbidden_suffixes
    )
    generated_prefixes = (
        "build-temp/", "example-bin/", "tests/lib/", "packages/lazarus/lib/",
    )
    compiler_outputs.extend(
        sorted(
            name for name in archive_files
            if any(name.startswith(prefix) for prefix in generated_prefixes)
        )
    )
    if compiler_outputs:
        raise RuntimeError(f"source archive contains compiler output: {compiler_outputs}")
    extracted_files = {
        path.relative_to(root).as_posix()
        for path in root.rglob("*")
        if path.is_file()
    }
    if extracted_files != archive_files:
        missing = sorted(archive_files - extracted_files)[:10]
        extra = sorted(extracted_files - archive_files)[:10]
        raise RuntimeError(
            f"extracted source tree differs from archive: missing={missing}, extra={extra}"
        )
    return {
        "archive": archive.name,
        "sha256": digest,
        "files": len(archive_files),
        "clean_tree": True,
    }


def verify_offline_documentation_archive(
    archive: Path, checksum: Path, extraction: Path, release: str
) -> Path:
    """Verify and extract the generated offline HTML archive safely."""
    verify_archive_checksum(archive, checksum)
    prefix = f"mathlib-fp-docs-{release}/"
    with zipfile.ZipFile(archive) as bundle:
        files = [item.filename for item in bundle.infolist() if not item.is_dir()]
        required = {
            prefix + "index.html",
            prefix + "release.json",
            prefix + "search-index.json",
        }
        if not required.issubset(files):
            raise RuntimeError(
                f"offline documentation archive is missing {sorted(required - set(files))}"
            )
        for name in files:
            normalized = name.replace("\\", "/")
            if not normalized.startswith(prefix) or ".." in Path(normalized).parts:
                raise RuntimeError(f"unsafe offline documentation member {name!r}")
        if extraction.exists():
            shutil.rmtree(extraction)
        extraction.mkdir(parents=True)
        bundle.extractall(extraction)
    return extraction / prefix.rstrip("/")


def verify_heaptrc_output(output: str) -> None:
    summaries = re.findall(
        r"(?im)^\s*(\d+)\s+unfreed\s+memory\s+blocks\s*:\s*(\d+)\s*$",
        output,
    )
    if not summaries:
        raise RuntimeError(
            "checked-heap: heaptrc produced no unfreed-block summary\n"
            f"Captured heaptrc output:\n{output_tail(output)}"
        )
    nonzero = [
        (int(blocks), int(size))
        for blocks, size in summaries
        if int(blocks) != 0 or int(size) != 0
    ]
    if nonzero:
        blocks, size = nonzero[-1]
        raise RuntimeError(
            f"checked-heap: heaptrc reported {blocks} unfreed blocks "
            f"({size} bytes)\nCaptured heaptrc output:\n{output_tail(output)}"
        )


def compile_and_run_tests(
    qualification: Qualification, compiler: str, label: str, flags: list[str],
) -> None:
    directory = qualification.work / "tests" / label
    units = directory / "units"
    binaries = directory / "bin"
    units.mkdir(parents=True, exist_ok=True)
    binaries.mkdir(parents=True, exist_ok=True)
    qualification.run(
        f"tests-{label}-compile",
        [
            compiler, "-B", *flags, "-FcUTF8", f"-Fu{ROOT / 'src'}",
            f"-FU{units}", f"-FE{binaries}", str(ROOT / "tests" / "TestRunner.lpr"),
        ],
    )
    run_name = f"tests-{label}-run"
    heap_log = directory / "heaptrc.log"
    run_env = None
    if label == "checked-heap":
        heap_log.unlink(missing_ok=True)
        run_env = {"HEAPTRC": f"log={heap_log}"}
    output = qualification.run(
        run_name,
        [str(executable_path(binaries, "TestRunner")), "-a", "--format=plain"],
        env=run_env,
    )
    try:
        verify_test_output(label, output)
        if label == "checked-heap":
            try:
                heap_output = heap_log.read_text(
                    encoding="utf-8", errors="replace"
                )
            except OSError as exc:
                raise RuntimeError(
                    f"checked-heap: cannot read heaptrc log {heap_log}: {exc}\n"
                    f"Captured test output:\n{output_tail(output)}"
                ) from exc
            verify_heaptrc_output(heap_output)
    except RuntimeError:
        qualification.results[-1]["status"] = "failed"
        raise


def build_and_run_examples(
    qualification: Qualification, compiler: str,
) -> None:
    directory = qualification.work / "examples"
    units = directory / "units"
    binaries = directory / "bin"
    units.mkdir(parents=True, exist_ok=True)
    binaries.mkdir(parents=True, exist_ok=True)
    for source in sorted((ROOT / "examples").glob("*.pas")):
        qualification.run(
            f"example-{source.stem}-compile",
            [
                compiler, "-B", "-FcUTF8", f"-Fu{ROOT / 'src'}",
                f"-FU{units}", f"-FE{binaries}", str(source),
            ],
        )
        qualification.run(
            f"example-{source.stem}-run",
            [str(executable_path(binaries, source.stem))],
            timeout=120,
        )
    qualification.run(
        "example-output-contracts",
        [
            sys.executable, str(ROOT / "tools" / "check_example_output.py"),
            "--bin-dir", str(binaries),
        ],
    )


def array_gates(qualification: Qualification, compiler: str, release: str) -> None:
    """Run the fault checks available in each release's source archives."""
    version = tuple(int(part) for part in release.split("."))
    for first, name, script in (
        ((2, 26, 0), "ndarray-mutations", "check_ndarray_mutations.py"),
        ((2, 27, 0), "array-reduction-mutations", "check_array_reduction_mutations.py"),
        ((2, 28, 0), "axis-permutation-mutations", "check_axis_permutation_mutations.py"),
        ((2, 29, 0), "multi-axis-mutations", "check_multi_axis_mutations.py"),
        ((2, 31, 0), "vector-mutations", "check_vector_mutations.py"),
        ((2, 32, 0), "view-mutations", "check_view_mutations.py"),
    ):
        if version >= first:
            qualification.run(
                name, [sys.executable, str(ROOT / "tools" / script), "--compiler", compiler,
                       "--work-dir", str(qualification.work / name)],
                timeout=1200,
            )


def fir_gates(qualification: Qualification, compiler: str) -> None:
    """Check the windowed-sinc design and complex response independently."""
    for name, script in (
        ("fir-response", "benchmarks/run_fir_evidence.py"),
        ("fir-mutations", "tools/check_fir_mutations.py"),
    ):
        qualification.run(
            name, [sys.executable, str(ROOT / script), "--compiler", compiler,
                   "--work-dir", str(qualification.work / name)],
            timeout=1200,
        )


def checkpoint_gates(qualification: Qualification, compiler: str) -> None:
    """Exercise the archive's own fixtures, legacy reader and DSP checkpoint code."""
    probe = ROOT / "benchmarks" / "checkpoints"
    qualification.run(
        "checkpoint-fixtures", [sys.executable, str(probe / "fixtures.py"), "--check"],
    )
    qualification.run(
        "checkpoint-replay",
        [sys.executable, str(probe / "run.py"), "--compiler", compiler,
         "--out", str(qualification.work / "checkpoints")],
        timeout=1200,
    )
    qualification.run(
        "checkpoint-mutations",
        [sys.executable, str(ROOT / "tools/check_checkpoint_mutations.py"),
         "--compiler", compiler, "--work-dir", str(qualification.work / "checkpoint-mutations")],
        timeout=1800,
    )


def documentation_gates(
    qualification: Qualification, compiler: str, release: str,
) -> None:
    qualification.run(
        "pls-reference-fixtures",
        [sys.executable, str(ROOT / "tools" / "generate_pls_reference.py"), "--check"],
    )
    qualification.run(
        "glm-reference-fixtures",
        [sys.executable, str(ROOT / "tools" / "generate_glm_reference.py"), "--check"],
    )
    qualification.run(
        "sos-iir-reference-fixtures",
        [
            sys.executable,
            str(ROOT / "tools" / "generate_sos_iir_reference.py"),
            "--check",
        ],
    )
    qualification.run(
        "wavelet-dct-reference-fixtures",
        [sys.executable, str(ROOT / "tools" / "generate_wavelet_dct_fixtures.py"),
         "--check"],
    )
    qualification.run(
        "exact-arithmetic-reference-fixtures",
        [
            sys.executable,
            str(ROOT / "tools" / "generate_exact_arithmetic_reference.py"),
            "--check",
        ],
    )
    for script in (
        "test_api_decision.py",
        "test_api_snapshot.py",
        "test_doc_examples.py",
        "test_example_output.py",
        "test_build_docs.py",
        "test_documentation_workflow.py",
        "test_built_docs.py",
        "test_release_state.py",
        "test_numerical_evidence.py",
        "test_numerical_mutation.py",
        "test_performance_evidence.py",
        "test_portability_evidence.py",
        "test_migration_rehearsal.py",
        "test_workflow_qualification.py",
        "test_convergence.py",
        "check_docs.py",
        "check_api_decision.py",
        "check_numerical_evidence.py",
        "check_convergence.py",
    ):
        qualification.run(
            script.removesuffix(".py"),
            [sys.executable, str(ROOT / "tools" / script)],
        )
    if release == "2.0.0":
        qualification.run(
            "promotion-2.0",
            [sys.executable, str(ROOT / "tools" / "check_promotion_2_0.py")],
        )
    qualification.run(
        "documentation-execution",
        [
            sys.executable, str(ROOT / "tools" / "check_doc_examples.py"),
            "--compiler", compiler,
            "--work-dir", str(qualification.work / "doc-examples"),
        ],
    )
    qualification.run(
        "numerical-mutation",
        [
            sys.executable, str(ROOT / "tools" / "run_numerical_mutation.py"),
            "--compiler", compiler,
            "--work-dir", str(qualification.work / "numerical-mutation"),
        ],
        timeout=1800,
    )
    site = qualification.work / "docs-site" / release
    archive = qualification.work / f"mathlib-fp-docs-{release}.zip"
    qualification.run(
        "documentation-build",
        [
            sys.executable, str(ROOT / "tools" / "build_docs.py"),
            "--release", release,
            "--output", str(site),
            "--offline-archive", str(archive),
        ],
    )
    qualification.run(
        "documentation-built-links",
        [
            sys.executable, str(ROOT / "tools" / "check_built_docs.py"),
            "--site", str(site), "--release", release,
        ],
    )
    extracted_site = verify_offline_documentation_archive(
        archive,
        archive.with_name(archive.name + ".sha256"),
        qualification.work / "offline-docs-extracted",
        release,
    )
    qualification.run(
        "documentation-offline-archive-links",
        [
            sys.executable, str(ROOT / "tools" / "check_built_docs.py"),
            "--site", str(extracted_site), "--release", release,
        ],
    )


def package_gate(
    qualification: Qualification, lazbuild: str,
) -> None:
    profile = qualification.work / "lazarus-profile"
    profile.mkdir(parents=True, exist_ok=True)
    qualification.run(
        "lazarus-package",
        [
            lazbuild, f"--pcp={profile}", "--build-all",
            str(ROOT / "packages" / "lazarus" / "mathlib_fp.lpk"),
        ],
        timeout=900,
    )


def benchmark_gate(
    qualification: Qualification, compiler: str, release: str,
) -> None:
    directory = qualification.work / "benchmark"
    directory.mkdir(parents=True, exist_ok=True)
    qualification.run(
        "benchmark-compile",
        [
            compiler, "-B", "-O3", "-FcUTF8", f"-Fu{ROOT / 'src'}",
            f"-Fu{ROOT / 'benchmarks'}",
            f"-FU{directory}", f"-FE{directory}",
            str(ROOT / "benchmarks" / "BenchmarkRunner.lpr"),
        ],
        timeout=900,
    )
    qualification.run(
        "benchmark-run",
        [str(executable_path(directory, "BenchmarkRunner"))],
        timeout=1800,
    )
    validation = [
        sys.executable,
        str(ROOT / "tools" / "check_performance_evidence.py"),
    ]
    release_manifest = (
        ROOT / "docs" / "releases" / release / "performance-evidence.json"
    )
    if release_manifest.is_file():
        validation.extend(["--manifest", str(release_manifest)])
    validation.extend([
        "--compiler", compiler,
        "--captured-output", str(qualification.logs / "benchmark-run.log"),
        "--work-dir", str(directory),
        "--result", str(qualification.work / "performance-results.json"),
    ])
    qualification.run("benchmark-validate", validation)
    qualification.run(
        "wavelet-dct-benchmark-compile",
        [compiler, "-B", "-O3", "-FcUTF8", f"-Fu{ROOT / 'src'}",
         f"-Fu{ROOT / 'benchmarks'}", f"-FU{directory}", f"-FE{directory}",
         str(ROOT / "benchmarks" / "WaveletDCTBenchmarkRunner.lpr")],
    )
    qualification.run(
        "wavelet-dct-benchmark-run",
        [str(executable_path(directory, "WaveletDCTBenchmarkRunner"))],
    )


def simd_gates(qualification: Qualification, compiler: str, benchmark: bool) -> None:
    """Verify the opt-in build from the archive, even on fallback targets."""
    qualification.run(
        "simd-evidence-contract",
        [sys.executable, str(ROOT / "tools/test_integrated_simd.py")],
    )
    compile_and_run_tests(qualification, compiler, "dense-sse2", ["-O3", "-dMFP_DENSE_SSE2"])
    cpu = qualification.run("simd-cpu", [compiler, "-iTP"]).strip()
    system = qualification.run("simd-os", [compiler, "-iTO"]).strip().lower()
    if cpu != "x86_64" or system not in ("win64", "linux"):
        return
    qualification.run(
        "simd-mutations",
        [sys.executable, str(ROOT / "tools/check_simd_mutations.py"),
         "--compiler", compiler, "--work-dir", str(qualification.work / "simd-mutations")],
        timeout=900,
    )
    if benchmark:
        qualification.run(
            "simd-integrated",
            [sys.executable, str(ROOT / "benchmarks/run_integrated_simd.py"),
             "--compiler", compiler, "--work-dir", str(qualification.work / "simd-integrated")],
            timeout=1800,
        )


def avx2_gates(qualification: Qualification, compiler: str, benchmark: bool) -> None:
    """Exercise the public build everywhere. Only time a native AVX2 host."""
    qualification.run("avx2-evidence-contract", [sys.executable, str(ROOT / "tools/test_avx2_study.py")])
    compile_and_run_tests(qualification, compiler, "dense-avx2", ["-O3", "-dMFP_DENSE_AVX2"])
    cpu = qualification.run("avx2-cpu", [compiler, "-iTP"]).strip()
    system = qualification.run("avx2-os", [compiler, "-iTO"]).strip().lower()
    if cpu != "x86_64" or system not in ("win64", "linux"):
        return
    out = qualification.work / "avx2-probe"
    out.mkdir(parents=True, exist_ok=True)
    qualification.run("avx2-probe-compile", [
        compiler, "-B", "-O3", "-FcUTF8", "-dMFP_STUDY_AVX2",
        f"-Fu{ROOT / 'src'}", f"-Fu{ROOT / 'benchmarks'}", f"-FU{out}", f"-FE{out}",
        str(ROOT / "benchmarks/SimdDoubleEvidence.lpr"),
    ])
    probe = qualification.run("avx2-probe", [str(executable_path(out, "SimdDoubleEvidence"))])
    if "native AVX2=FALSE" in probe:
        return
    if "native AVX2=TRUE" not in probe:
        raise RuntimeError("Missing AVX2 dispatch evidence")
    qualification.run("avx2-mutations", [
        sys.executable, str(ROOT / "tools/check_simd_mutations.py"), "--avx2",
        "--compiler", compiler, "--work-dir", str(qualification.work / "avx2-mutations"),
    ], timeout=900)
    if benchmark:
        qualification.run("avx2-integrated", [
            sys.executable, str(ROOT / "benchmarks/run_integrated_simd.py"), "--avx2",
            "--compiler", compiler, "--work-dir", str(qualification.work / "avx2-integrated"),
        ], timeout=1800)


def portability_gate(
    qualification: Qualification, compiler: str,
) -> None:
    qualification.run(
        "portability-evidence",
        [
            sys.executable,
            str(ROOT / "tools" / "check_portability_evidence.py"),
            "--compiler", compiler,
            "--work-dir", str(qualification.work / "portability"),
            "--result", str(qualification.work / "portability-results.json"),
        ],
    )


def migration_rehearsal_gate(
    qualification: Qualification, compiler: str,
) -> None:
    qualification.run(
        "migration-rehearsal",
        [
            sys.executable,
            str(ROOT / "tools" / "check_migration_rehearsal.py"),
            "--compiler", compiler,
            "--work-dir", str(qualification.work / "migration-rehearsal"),
            "--result", str(qualification.work / "migration-results.json"),
        ],
    )


def workflow_qualification_gate(
    qualification: Qualification, compiler: str,
) -> None:
    qualification.run(
        "workflow-qualification",
        [
            sys.executable,
            str(ROOT / "tools" / "check_workflow_qualification.py"),
            "--compiler", compiler,
            "--work-dir", str(qualification.work / "workflow-qualification"),
            "--result", str(qualification.work / "workflow-results.json"),
        ],
    )


def convergence_gate(
    qualification: Qualification,
) -> None:
    qualification.run(
        "convergence",
        [
            sys.executable,
            str(ROOT / "tools" / "check_convergence.py"),
        ],
    )


def validate_source_qualification(
    source_archive: Path | None,
    source_checksum: Path | None,
    network_isolated: bool,
) -> dict[str, object]:
    """Validate source-archive/checksum/network-isolation CLI couplings.

    Archive and checksum verification work independently of network isolation:
    any platform can verify a checksummed clean archive from an extracted tree.
    Network isolation remains an optional additional challenge and still
    requires a verified source archive.
    """
    if bool(source_archive) != bool(source_checksum):
        raise RuntimeError(
            "--source-archive and --source-checksum must be supplied together"
        )
    if network_isolated and not source_archive:
        raise RuntimeError("--network-isolated requires a verified source archive")
    context: dict[str, object] = {"network_isolated": network_isolated}
    if network_isolated:
        verify_network_isolated()
    if source_archive:
        context["source_archive"] = verify_clean_source_archive(
            ROOT,
            source_archive.resolve(),
            source_checksum.resolve(),
        )
    return context


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--release", required=True)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--lazbuild", default="lazbuild")
    parser.add_argument(
        "--work-dir", type=Path, default=Path("build-temp/release-qualification")
    )
    parser.add_argument(
        "--result", type=Path,
        default=Path("build-temp/release-qualification/results.json"),
    )
    parser.add_argument("--skip-package", action="store_true")
    parser.add_argument("--skip-benchmark", action="store_true")
    parser.add_argument("--source-archive", type=Path)
    parser.add_argument("--source-checksum", type=Path)
    parser.add_argument("--network-isolated", action="store_true")
    args = parser.parse_args()

    work = (ROOT / args.work_dir).resolve()
    result = (ROOT / args.result).resolve()
    qualification = Qualification(work, result)
    compiler_version = "unknown"
    try:
        qualification.context.update(
            validate_source_qualification(
                args.source_archive,
                args.source_checksum,
                args.network_isolated,
            )
        )
        compiler_version = qualification.run(
            "compiler-version", [args.compiler, "-iV"], timeout=30
        ).strip()
        if compiler_version != "3.2.2":
            qualification.results[-1]["status"] = "failed"
            raise RuntimeError(
                f"release qualification requires FPC 3.2.2, found {compiler_version}"
            )
        qualification.run(
            "test-qualify-release",
            [sys.executable, str(ROOT / "tools" / "test_qualify_release.py")],
        )
        compile_and_run_tests(qualification, args.compiler, "normal", [])
        compile_and_run_tests(
            qualification, args.compiler, "optimized", ["-O3"]
        )
        compile_and_run_tests(
            qualification, args.compiler, "checked-heap",
            ["-Ci", "-Cr", "-Co", "-Ct", "-Sa", "-gl", "-gh"],
        )
        build_and_run_examples(qualification, args.compiler)
        documentation_gates(qualification, args.compiler, args.release)
        migration_rehearsal_gate(qualification, args.compiler)
        workflow_qualification_gate(qualification, args.compiler)
        if tuple(int(part) for part in args.release.split('.')) >= (2, 14, 0):
            qualification.run(
                "prediction-persistence-consumer",
                [sys.executable, str(ROOT / "tools/check_prediction_persistence.py"),
                 "--compiler", args.compiler,
                 "--work-dir", str(qualification.work / "prediction-persistence")],
            )
        if tuple(int(part) for part in args.release.split('.')) >= (2, 15, 0):
            qualification.run(
                "parallel-multiply-contract",
                [sys.executable, str(ROOT / "tools/test_parallel_multiply.py")],
            )
            qualification.run(
                "parallel-multiply-evidence",
                [sys.executable, str(ROOT / "tools/check_parallel_multiply.py"),
                 "--compiler", args.compiler,
                 "--work-dir", str(qualification.work / "parallel-multiply"),
                 "--result",
                 str(qualification.work / "parallel-multiply-results.json")],
                timeout=1800,
            )
        if tuple(int(part) for part in args.release.split('.')) >= (2, 19, 0):
            simd_gates(qualification, args.compiler, not args.skip_benchmark)
        if tuple(int(part) for part in args.release.split('.')) >= (2, 33, 0):
            avx2_gates(qualification, args.compiler, not args.skip_benchmark)
        if tuple(int(part) for part in args.release.split('.')) >= (2, 34, 0):
            qualification.run("team-evidence", [
                sys.executable, str(ROOT / "tools/test_worker_study.py")])
            qualification.run("team-mutations", [
                sys.executable, str(ROOT / "tools/check_team_mutations.py"),
                "--compiler", args.compiler,
                "--work-dir", str(qualification.work / "team-mutations"),
            ], timeout=900)
        if tuple(int(part) for part in args.release.split('.')) >= (2, 35, 0):
            qualification.run("repeated-solve-evidence", [
                sys.executable, str(ROOT / "tools/test_repeated_solves.py")])
        if tuple(int(part) for part in args.release.split('.')) >= (2, 20, 0):
            qualification.run(
                "truncated-pca-fixture",
                [sys.executable, str(ROOT / "tools/generate_truncated_pca_reference.py"),
                 "--check"],
            )
            qualification.run(
                "truncated-pca-mutations",
                [sys.executable, str(ROOT / "tools/check_truncated_pca_mutations.py"),
                 "--compiler", args.compiler,
                 "--work-dir", str(qualification.work / "truncated-pca-mutations")],
                timeout=1800,
            )
        if tuple(int(part) for part in args.release.split('.')) >= (2, 21, 0):
            qualification.run(
                "masked-kalman-reference",
                [sys.executable, str(ROOT / "tools/test_masked_kalman_reference.py")],
            )
            qualification.run(
                "masked-kalman-fixture",
                [sys.executable, str(ROOT / "tools/generate_masked_kalman_reference.py"),
                 "--check"],
            )
            qualification.run(
                "masked-kalman-mutations",
                [sys.executable, str(ROOT / "tools/check_masked_kalman_mutations.py"),
                 "--compiler", args.compiler,
                 "--work-dir", str(qualification.work / "masked-kalman-mutations")],
                timeout=1800,
            )
        if tuple(int(part) for part in args.release.split('.')) >= (2, 22, 0):
            qualification.run(
                "kalman-smoothing-reference",
                [sys.executable, str(ROOT / "tools/test_kalman_smoothing_reference.py")],
            )
            qualification.run(
                "kalman-smoothing-fixture",
                [sys.executable, str(ROOT / "tools/generate_kalman_smoothing_reference.py"),
                 "--check"],
            )
            qualification.run(
                "kalman-smoothing-mutations",
                [sys.executable, str(ROOT / "tools/check_kalman_smoothing_mutations.py"),
                 "--compiler", args.compiler,
                 "--work-dir", str(qualification.work / "kalman-smoothing-mutations")],
                timeout=1800,
            )
        if tuple(int(part) for part in args.release.split('.')) >= (2, 23, 0):
            qualification.run(
                "resampling-reference",
                [sys.executable, str(ROOT / "tools/test_resampling_reference.py")],
            )
            qualification.run(
                "resampling-evidence",
                [sys.executable, str(ROOT / "benchmarks/run_resampling_evidence.py"),
                 "--compiler", args.compiler,
                 "--work-dir", str(qualification.work / "resampling-evidence")],
                timeout=900,
            )
            qualification.run(
                "resampling-mutations",
                [sys.executable, str(ROOT / "tools/check_resampling_mutations.py"),
                 "--compiler", args.compiler,
                 "--work-dir", str(qualification.work / "resampling-mutations")],
                timeout=1800,
            )
        checkpoint_gates(qualification, args.compiler)
        fir_gates(qualification, args.compiler)
        array_gates(qualification, args.compiler, args.release)
        convergence_gate(qualification)
        portability_gate(qualification, args.compiler)
        if not args.skip_package:
            package_gate(qualification, args.lazbuild)
        if not args.skip_benchmark:
            benchmark_gate(qualification, args.compiler, args.release)
    except (OSError, RuntimeError, subprocess.TimeoutExpired, ValueError) as exc:
        qualification.write_results(args.release, compiler_version)
        print(exc, file=sys.stderr)
        return 1
    qualification.write_results(args.release, compiler_version)
    print(
        f"Release qualification passed: {len(qualification.results)} gates; "
        f"results written to {result}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
