"""Regression checks for release qualification and documentation workflows."""

from __future__ import annotations

import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent


class ReleaseQualificationWorkflowTests(unittest.TestCase):
    def setUp(self) -> None:
        self.workflow = (ROOT / ".github/workflows/release-qualification.yml").read_text(
            encoding="utf-8"
        )

    def test_resolves_release_version_from_selected_source_ref(self) -> None:
        self.assertIn("source_ref: ${{ steps.source.outputs.ref }}", self.workflow)
        self.assertIn("ref: ${{ steps.source.outputs.ref }}", self.workflow)
        self.assertIn("python3 tools/release_tags.py", self.workflow)
        self.assertIn("ref: ${{ needs.resolve.outputs.source_ref }}", self.workflow)

    def test_keeps_platform_specific_archive_gates(self) -> None:
        linux = self.workflow.split("  windows-clean-archive:", 1)[0]
        windows = self.workflow.split("  windows-clean-archive:", 1)[1]
        self.assertIn("--network-isolated", linux)
        self.assertIn("--source-archive", linux)
        self.assertIn("--source-archive", windows)
        self.assertNotIn("--network-isolated", windows)

    def test_offline_gate_isolates_only_the_qualification_process(self) -> None:
        step = self.workflow.split("Run Linux qualification offline", 1)[1].split(
            "Publish Linux qualification evidence", 1
        )[0]
        self.assertIn('unshare --net --setgid "$(id -g)" --setuid "$(id -u)"', step)
        self.assertIn("python3 tools/qualify_release.py", step)
        self.assertIn("--network-isolated", step)
        self.assertNotIn("iptables", step)

    def test_qualifies_release_branches_on_push(self) -> None:
        self.assertIn("branches: ['release/*']", self.workflow)
        self.assertIn("--source-archive", self.workflow)


class DocumentationWorkflowTests(unittest.TestCase):
    def setUp(self) -> None:
        self.workflow = (ROOT / ".github/workflows/documentation.yml").read_text(
            encoding="utf-8"
        )

    def test_resolves_version_from_the_documentation_source_ref(self) -> None:
        self.assertIn("INPUT_RELEASE_REF: ${{ inputs.release_ref }}", self.workflow)
        self.assertIn("source_ref=\"$INPUT_RELEASE_REF\"", self.workflow)
        self.assertIn("source_ref=\"$RELEASE_TAG\"", self.workflow)
        self.assertIn("source_ref: ${{ steps.source.outputs.ref }}", self.workflow)
        self.assertIn("ref: ${{ steps.source.outputs.ref }}", self.workflow)
        self.assertIn("release=$(cat current/VERSION)", self.workflow)
        self.assertIn("ref: ${{ needs.resolve.outputs.source_ref }}", self.workflow)

    def test_keeps_release_candidates_off_stable_pages(self) -> None:
        self.assertIn("needs.resolve.outputs.tag_kind != 'rc'", self.workflow)
        self.assertIn(
            "needs.resolve.outputs.tag_kind == 'stable'", self.workflow
        )
        self.assertIn("python3 current/tools/release_tags.py", self.workflow)

    def test_builds_the_published_stable_documentation_path(self) -> None:
        self.assertIn("fetch-depth: 0", self.workflow)
        self.assertIn("current/tools/publish_docs.py", self.workflow)
        self.assertIn("current/tools/check_built_docs.py --site site", self.workflow)
        self.assertIn("sha256sum -c", self.workflow)
        import json
        releases = json.loads((ROOT / "docs/versions.json").read_text())["versions"]
        refs = {r["release"]: r["source_ref"] for r in releases}
        for release in ("1.10.0", "2.0.0"):
            self.assertEqual(refs[release], "v" + release)

    def test_manual_tag_rebuild_attaches_stable_offline_docs(self) -> None:
        self.assertIn('elif [[ "$INPUT_RELEASE_REF" =~ ^v', self.workflow)
        self.assertIn('--tag "$INPUT_RELEASE_REF"', self.workflow)
        self.assertIn(
            "if: needs.resolve.outputs.tag_kind == 'stable'", self.workflow
        )
        self.assertIn('gh release upload "v${{ needs.resolve.outputs.release }}"', self.workflow)


if __name__ == "__main__":
    unittest.main()
