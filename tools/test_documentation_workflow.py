#!/usr/bin/env python3
"""Keep every retained release in the documentation publishing matrix."""

from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

from publish_docs import validate_source


ROOT = Path(__file__).resolve().parent.parent
WORKFLOW = ROOT / ".github" / "workflows" / "documentation.yml"
VERSIONS = ROOT / "docs" / "versions.json"


class DocumentationWorkflowTests(unittest.TestCase):
    def test_candidate_branch_only_identifies_current_checkout_preview(self) -> None:
        manifest = {"current": "2.26.0", "release_state": "candidate"}
        row = {"release": "2.26.0", "source_ref": "release/2.26.0"}
        validate_source(row, True, manifest)
        for preview, release, ref, state in (
            (False, "2.26.0", "release/2.26.0", "candidate"),
            (True, "2.25.0", "release/2.25.0", "candidate"),
            (True, "2.26.0", "release/2.25.0", "candidate"),
            (True, "2.26.0", "release/2.26.0", "stable"),
        ):
            with self.subTest(preview=preview, release=release, ref=ref, state=state):
                with self.assertRaises(ValueError):
                    validate_source(
                        {"release": release, "source_ref": ref},
                        preview,
                        dict(manifest, release_state=state),
                    )

    def test_every_archived_release_has_a_checkout_and_site_build(self) -> None:
        manifest = json.loads(VERSIONS.read_text(encoding="utf-8"))
        workflow = WORKFLOW.read_text(encoding="utf-8")
        self.assertIn("fetch-depth: 0", workflow)
        self.assertIn("python current/tools/publish_docs.py --preview", workflow)
        self.assertIn("python current/tools/check_built_docs.py --site site", workflow)

        # The publisher now reads the catalogue directly from a full checkout.
        publisher = (ROOT / "tools/publish_docs.py").read_text(encoding="utf-8")
        self.assertIn(
            'pool.map(partial(build_release, site, args.preview), MANIFEST["versions"])',
            publisher,
        )
        self.assertIn(
            '["git", "archive", "--format=zip", "-0", "-o", archive, ref]', publisher
        )
        self.assertIn(
            'publish(snapshot, base / "stage", site / release, release, ref)', publisher
        )
        seen = set()
        for entry in manifest["versions"]:
            release = entry["release"]
            self.assertNotIn(release, seen)
            seen.add(release)
            if release != manifest["current"]:
                self.assertRegex(
                    entry["source_ref"],
                    rf"^(?:v|V|v\.){re.escape(release)}$|^[0-9a-f]{{40}}$",
                )
        self.assertIn(manifest["current"], seen)


if __name__ == "__main__":
    unittest.main()
