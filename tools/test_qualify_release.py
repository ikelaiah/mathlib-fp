#!/usr/bin/env python3
"""Unit tests for release-qualification output validation."""

from __future__ import annotations

import hashlib
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest.mock import MagicMock, patch

from qualify_release import (
    array_gates,
    checkpoint_gates,
    fir_gates,
    output_tail,
    avx2_gates,
    simd_gates,
    validate_source_qualification,
    verify_clean_source_archive,
    verify_heaptrc_output,
    verify_network_isolated,
    verify_offline_documentation_archive,
)


class ArrayGateTests(unittest.TestCase):
    def test_release_selects_available_fault_checks(self) -> None:
        for release, expected in (
            ("2.25.1", []),
            ("2.26.0", ["ndarray-mutations"]),
            ("2.27.0", ["ndarray-mutations", "array-reduction-mutations"]),
            ("2.28.0", ["ndarray-mutations", "array-reduction-mutations",
                        "axis-permutation-mutations"]),
            ("2.29.0", ["ndarray-mutations", "array-reduction-mutations",
                        "axis-permutation-mutations", "multi-axis-mutations"]),
            ("2.31.0", ["ndarray-mutations", "array-reduction-mutations",
                        "axis-permutation-mutations", "multi-axis-mutations", "vector-mutations"]),
            ("2.32.0", ["ndarray-mutations", "array-reduction-mutations",
                        "axis-permutation-mutations", "multi-axis-mutations", "vector-mutations",
                        "view-mutations"]),
        ):
            with self.subTest(release=release):
                gate = MagicMock(work=Path("build-temp"))
                array_gates(gate, "selected-fpc", release)
                calls = gate.run.call_args_list
                self.assertEqual([c.args[0] for c in calls], expected)
                for call in calls:
                    name, args = call.args
                    self.assertEqual(Path(args[1]).name, "check_" + name.replace("-", "_") + ".py")
                    self.assertEqual(args[2:], ["--compiler", "selected-fpc",
                                                "--work-dir", str(gate.work / name)])


class FIRGateTests(unittest.TestCase):
    def test_reference_and_mutations_use_selected_compiler(self) -> None:
        gate = MagicMock(work=Path("build-temp"))
        fir_gates(gate, "selected-fpc")
        calls = gate.run.call_args_list
        self.assertEqual([c.args[0] for c in calls], ["fir-response", "fir-mutations"])
        for call in calls:
            args = call.args[1]
            self.assertEqual(args[args.index("--compiler") + 1], "selected-fpc")
            self.assertEqual(Path(args[-1]), gate.work / call.args[0])


class CheckpointGateTests(unittest.TestCase):
    def test_fixture_check_precedes_replay_and_faults(self) -> None:
        gate = MagicMock(work=Path("build-temp"))
        checkpoint_gates(gate, "selected-fpc")
        calls = gate.run.call_args_list
        self.assertEqual([c.args[0] for c in calls],
                         ["checkpoint-fixtures", "checkpoint-replay", "checkpoint-mutations"])
        self.assertIn("--check", calls[0].args[1])
        for call in calls[1:]:
            args = call.args[1]
            self.assertEqual(args[args.index("--compiler") + 1], "selected-fpc")


class SimdGateTests(unittest.TestCase):
    def test_release_profiles_and_optional_timings(self) -> None:
        for cpu, system, timings, expected in (
            ("x86_64", "win64", True, ["simd-mutations", "simd-integrated"]),
            ("x86_64", "linux", False, ["simd-mutations"]),
            ("i386", "win32", True, []),
            ("aarch64", "linux", True, []),
        ):
            with self.subTest(cpu=cpu, system=system, timings=timings):
                gate = MagicMock(work=Path("build-temp"))
                gate.run.side_effect = ["", cpu, system, *expected]
                with patch("qualify_release.compile_and_run_tests") as build:
                    simd_gates(gate, "fpc", timings)
                build.assert_called_once_with(
                    gate, "fpc", "dense-sse2", ["-O3", "-dMFP_DENSE_SSE2"])
                self.assertEqual([c.args[0] for c in gate.run.call_args_list],
                                 ["simd-evidence-contract", "simd-cpu", "simd-os", *expected])


    def test_avx2_native_and_fallback_profiles(self):
        for cpu, native, timings in (("i386", None, True), ("x86_64", False, True),
                                     ("x86_64", True, True), ("x86_64", True, False)):
            with self.subTest(cpu=cpu, native=native, timings=timings):
                gate = MagicMock(work=MagicMock())
                gate.run.side_effect = ["", cpu, "linux", "", f"native AVX2={str(native).upper()}", "", ""]
                with patch("qualify_release.compile_and_run_tests") as build:
                    avx2_gates(gate, "fpc", timings)
                build.assert_called_once_with(
                    gate, "fpc", "dense-avx2", ["-O3", "-dMFP_DENSE_AVX2"])
                checks = [call.args[0] for call in gate.run.call_args_list]
                self.assertEqual("avx2-probe" in checks, native is not None)
                self.assertEqual("avx2-mutations" in checks, bool(native))
                self.assertEqual("avx2-integrated" in checks, bool(native and timings))


class HeaptrcValidationTests(unittest.TestCase):
    def test_accepts_zero_blocks_with_platform_spacing(self) -> None:
        verify_heaptrc_output(
            "Heap dump by heaptrc unit\n"
            "  0   unfreed memory blocks   :   0  \n"
        )

    def test_rejects_nonzero_blocks_with_diagnostics(self) -> None:
        with self.assertRaisesRegex(
            RuntimeError, r"2 unfreed blocks \(48 bytes\)"
        ):
            verify_heaptrc_output(
                "Heap dump by heaptrc unit\n"
                "2 unfreed memory blocks : 48\n"
                "Call trace for block 1\n"
            )

    def test_rejects_missing_summary_and_preserves_output(self) -> None:
        with self.assertRaisesRegex(RuntimeError, "heap tracing disabled"):
            verify_heaptrc_output("heap tracing disabled")

    def test_output_tail_is_bounded(self) -> None:
        self.assertEqual("short", output_tail("short", limit=10))
        self.assertTrue(output_tail("x" * 20, limit=10).endswith("x" * 10))


class ArchiveValidationTests(unittest.TestCase):
    def make_source_archive(self, root: Path, *, dirty: bool = False) -> tuple[Path, Path, Path]:
        source = root / "source"
        for directory in ("src", "docs", "examples", "tests", "tools", "packages/lazarus"):
            (source / directory).mkdir(parents=True, exist_ok=True)
            (source / directory / "fixture.txt").write_text(
                directory, encoding="utf-8"
            )
        for filename in ("README.md", "LICENSE.md", "RELEASING.md"):
            (source / filename).write_text(filename, encoding="utf-8")
        (source / "src" / "Unit.pas").write_text("unit Unit;", encoding="utf-8")
        (source / "packages" / "lazarus" / "mathlib_fp.lpk").write_text(
            "<CONFIG/>", encoding="utf-8"
        )
        if dirty:
            (source / ".git").mkdir()
        archive = root / "mathlib-fp-1.9.6.zip"
        with zipfile.ZipFile(archive, "w") as bundle:
            for path in sorted(source.rglob("*")):
                if path.is_file():
                    bundle.write(path, path.relative_to(source).as_posix())
        digest = hashlib.sha256(archive.read_bytes()).hexdigest()
        checksum = archive.with_name(archive.name + ".sha256")
        checksum.write_text(f"{digest}  {archive.name}\n", encoding="ascii")
        return source, archive, checksum

    def test_accepts_matching_clean_source_archive(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            source, archive, checksum = self.make_source_archive(Path(directory))

            evidence = verify_clean_source_archive(source, archive, checksum)

            self.assertEqual(hashlib.sha256(archive.read_bytes()).hexdigest(), evidence["sha256"])
            self.assertGreater(evidence["files"], 3)

    def test_rejects_checksum_mismatch_and_repository_state(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            source, archive, checksum = self.make_source_archive(Path(directory))
            checksum.write_text("0" * 64 + f"  {archive.name}\n", encoding="ascii")
            with self.assertRaisesRegex(RuntimeError, "checksum mismatch"):
                verify_clean_source_archive(source, archive, checksum)

        with tempfile.TemporaryDirectory() as directory:
            source, archive, checksum = self.make_source_archive(Path(directory), dirty=True)
            with self.assertRaisesRegex(RuntimeError, "repository-local .git"):
                verify_clean_source_archive(source, archive, checksum)

    def test_rejects_compiler_output_in_source_archive(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            source, _, _ = self.make_source_archive(Path(directory))
            (source / "src" / "Unit.ppu").write_bytes(b"compiled")
            archive = Path(directory) / "dirty.zip"
            with zipfile.ZipFile(archive, "w") as bundle:
                for path in sorted(source.rglob("*")):
                    if path.is_file():
                        bundle.write(path, path.relative_to(source).as_posix())
            digest = hashlib.sha256(archive.read_bytes()).hexdigest()
            checksum = archive.with_name(archive.name + ".sha256")
            checksum.write_text(f"{digest}  {archive.name}\n", encoding="ascii")

            with self.assertRaisesRegex(RuntimeError, "compiler output"):
                verify_clean_source_archive(source, archive, checksum)

    def test_extracts_checked_offline_documentation_archive(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            archive = root / "mathlib-fp-docs-1.9.6.zip"
            prefix = "mathlib-fp-docs-1.9.6/"
            with zipfile.ZipFile(archive, "w") as bundle:
                bundle.writestr(prefix + "index.html", "index")
                bundle.writestr(prefix + "release.json", "{}")
                bundle.writestr(prefix + "search-index.json", "[]")
            digest = hashlib.sha256(archive.read_bytes()).hexdigest()
            checksum = archive.with_name(archive.name + ".sha256")
            checksum.write_text(f"{digest}  {archive.name}\n", encoding="ascii")

            extracted = verify_offline_documentation_archive(
                archive, checksum, root / "extracted", "1.9.6"
            )

            self.assertTrue((extracted / "index.html").is_file())


class NetworkIsolationTests(unittest.TestCase):
    @patch("qualify_release.socket.create_connection", side_effect=OSError("blocked"))
    def test_accepts_blocked_outbound_connection(
        self, create_connection: MagicMock
    ) -> None:
        verify_network_isolated()
        create_connection.assert_called_once()

    @patch("qualify_release.socket.create_connection")
    def test_rejects_reachable_outbound_connection(
        self, create_connection: MagicMock
    ) -> None:
        connection = MagicMock()
        create_connection.return_value = connection

        with self.assertRaisesRegex(RuntimeError, "outbound network is reachable"):
            verify_network_isolated()

        connection.close.assert_called_once()


class SourceQualificationArgumentTests(unittest.TestCase):
    """CLI couplings between --source-archive/--source-checksum and --network-isolated."""

    def test_archive_verification_works_without_network_isolation(self) -> None:
        with patch("qualify_release.verify_network_isolated") as verify_network:
            with patch(
                "qualify_release.verify_clean_source_archive",
                return_value={"clean_tree": True, "sha256": "a" * 64},
            ) as verify_archive:
                context = validate_source_qualification(
                    Path("mathlib-fp-1.10.0.zip"),
                    Path("mathlib-fp-1.10.0.zip.sha256"),
                    network_isolated=False,
                )
            verify_archive.assert_called_once()
            verify_network.assert_not_called()
        self.assertFalse(context["network_isolated"])
        self.assertTrue(context["source_archive"]["clean_tree"])

    def test_network_isolation_still_runs_with_verified_archive(self) -> None:
        with patch("qualify_release.verify_network_isolated") as verify_network:
            with patch(
                "qualify_release.verify_clean_source_archive",
                return_value={"clean_tree": True, "sha256": "a" * 64},
            ) as verify_archive:
                context = validate_source_qualification(
                    Path("mathlib-fp-1.10.0.tar.gz"),
                    Path("mathlib-fp-1.10.0.tar.gz.sha256"),
                    network_isolated=True,
                )
            verify_archive.assert_called_once()
            verify_network.assert_called_once()
        self.assertTrue(context["network_isolated"])
        self.assertTrue(context["source_archive"]["clean_tree"])

    def test_network_isolation_requires_verified_source_archive(self) -> None:
        with self.assertRaisesRegex(
            RuntimeError,
            "--network-isolated requires a verified source archive",
        ):
            validate_source_qualification(None, None, network_isolated=True)

    def test_archive_and_checksum_are_supplied_together(self) -> None:
        with self.assertRaisesRegex(
            RuntimeError,
            "--source-archive and --source-checksum must be supplied together",
        ):
            validate_source_qualification(
                Path("mathlib-fp-1.10.0.zip"), None, network_isolated=False
            )


if __name__ == "__main__":
    unittest.main()
