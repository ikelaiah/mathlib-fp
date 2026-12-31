"""Publish the complete version catalogue using DocSprout 1.22.0.

Only read data from old releases. Project layout files are release metadata,
so translate them to native DocSprout layouts in a disposable directory.
"""

import argparse
import hashlib
import html
import json
import os
import re
import shutil
import subprocess
import tempfile
from concurrent.futures import ProcessPoolExecutor
from functools import partial
from pathlib import Path
from urllib.parse import quote, urlsplit
from zipfile import ZipFile

import build_docs as catalogue

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
MANIFEST = json.loads((DOCS / "versions.json").read_text(encoding="utf-8"))
CONFIG = json.loads((DOCS / "docsprout.json").read_text(encoding="utf-8"))
VERSIONS = tuple(
    (row["release"], row["release"] + "/index.html") for row in MANIFEST["versions"]
)
PROJECT = CONFIG["project"]["name"].lower()


def write_json(path, data):
    path.write_text(
        json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )


def prepare_layout(source, release, texts):
    groups = {}
    aliases = {}
    home = "index.md"
    layout = catalogue.load_layout(source / "layout.json", source, release)
    aliases = layout.aliases
    groups["Start here"] = [{"path": home, "title": "Overview"}]
    for path in sorted(texts):
        if path == home or path.startswith(("releases/", "decisions/", "design/")):
            continue
        folder = Path(path).parts[0] if "/" in path else "Guides"
        title = next(
            (
                line[2:].strip()
                for line in texts[path].splitlines()
                if line.startswith("# ")
            ),
            Path(path).stem,
        )
        groups.setdefault(folder.title(), []).append({"path": path, "title": title})
    visible = {item["path"] for pages in groups.values() for item in pages}
    extra = sorted(set(texts) - visible)
    navigation = [{"title": title, "pages": pages} for title, pages in groups.items()]
    if extra:
        # Preserve search and routes for internal/history records without
        # promoting them to the primary sidebar.
        navigation.append(
            {
                "title": "Archive records",
                "pages": [{"title": Path(p).stem, "path": p} for p in extra],
            }
        )
    return {
        "schema_version": 1,
        "home": {"path": home},
        "navigation": navigation,
    }, aliases


def stage_markdown(snapshot, staging, release, ref):
    from docsprout.markdown import LINK_COMPONENTS, render_markdown

    source = snapshot / "docs"
    docs = staging / "docs"
    docs.mkdir(parents=True)
    texts = {
        p.relative_to(source).as_posix(): p.read_text(encoding="utf-8")
        for p in sorted(source.rglob("*.md"))
    }
    layout, aliases = prepare_layout(source, release, texts)
    write_json(docs / "layout.json", layout)
    write_json(docs / "docsprout.json", CONFIG)
    for asset in (CONFIG["banner"]["path"], CONFIG.get("identity", {}).get("logo")):
        if asset:
            (staging / asset).parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / asset, staging / asset)

    # Preserve old inbound anchors when punctuation slug rules differ.
    fragments = {}
    for name, text in texts.items():
        old = catalogue.heading_outline(text)
        new = render_markdown(text, lambda url: url, source_name=name).headings
        ids = {anchor for _, _, anchor in new}
        fragments[name] = {
            a: b
            for (_, _, a), (_, _, b) in zip(old, [h for h in new if h[0] in (2, 3)])
            if a and a not in ids
        }

    def rewrite(match):
        image, label, url = match.groups()
        parts = urlsplit(url)
        if parts.scheme or parts.netloc:
            return match.group()
        target = (doc.parent / parts.path).resolve() if parts.path else doc
        if not target.is_relative_to(snapshot):
            raise ValueError(f"{doc}: link outside checkout: {url}")
        if name == "releases/1.9.0/api-reference.md" and parts.path.startswith("../"):
            target = (source / parts.path).resolve()
        if not target.exists() and parts.path in aliases:
            target = source / aliases[parts.path]
        if target.is_relative_to(source) and target.suffix == ".md":
            key = target.relative_to(source).as_posix()
            fragment = fragments.get(key, {}).get(parts.fragment, parts.fragment)
            dest = (
                os.path.relpath(target, doc.parent).replace(os.sep, "/")
                if parts.path
                else ""
            )
            if fragment:
                dest += "#" + fragment
        elif target.is_file() and target.suffix.lower() != ".md":
            relative = target.relative_to(snapshot)
            copy = docs / "downloads" / relative
            copy.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(target, copy)
            dest = os.path.relpath(copy, (docs / name).parent).replace(os.sep, "/")
        else:
            relative = quote(target.relative_to(snapshot).as_posix())
            kind = "tree" if target.is_dir() else "blob"
            dest = f"{MANIFEST['repository_url']}/{kind}/{ref}/{relative}"
            if parts.fragment:
                dest += "#" + parts.fragment
        return f"{image}[{label}]({dest})"

    for name, text in texts.items():
        doc = source / name
        path = docs / name
        path.parent.mkdir(parents=True, exist_ok=True)
        lines = []
        paragraph = []
        fenced = False
        for line in text.splitlines():
            if line.lstrip().startswith("```"):
                if paragraph:
                    lines.append(LINK_COMPONENTS.sub(rewrite, "\n".join(paragraph)))
                    paragraph.clear()
                lines.append(line)
                fenced = not fenced
            elif fenced:
                lines.append(line)
            else:
                paragraph.append(line)
        lines.append(LINK_COMPONENTS.sub(rewrite, "\n".join(paragraph)))
        path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return layout, fragments, aliases


def publish(snapshot, staging, output, release, ref):
    from docsprout.build import build_site

    layout, fragments, aliases = stage_markdown(snapshot, staging, release, ref)
    result = build_site(root=staging, output=output, release=release, versions=VERSIONS)
    metadata = f'<meta name="mathlib-release" content="{release}">'
    for name, anchors in fragments.items():
        route = (
            "index.html"
            if name == layout["home"]["path"]
            else Path(name).with_suffix(".html")
        )
        page = output / route
        text = page.read_text(encoding="utf-8").replace("</head>", metadata + "</head>")
        text = re.sub(r"<h2>Archive records</h2>.*?</nav>", "</nav>", text)
        for old, new in anchors.items():
            marker = f'id="{html.escape(new, quote=True)}"'
            if f'id="{old}"' not in text:
                text = text.replace(
                    marker + ">", marker + f'><span id="{old}"></span>', 1
                )
        if 'id="visual-theme"' not in text or 'id="version-select"' not in text:
            raise ValueError(f"Missing reader controls on {page}")
        page.write_text(text, encoding="utf-8")
    for legacy, canonical in aliases.items():
        redirect = output / Path(legacy).with_suffix(".html")
        target = output / Path(canonical).with_suffix(".html")
        redirect.parent.mkdir(parents=True, exist_ok=True)
        redirect.write_text(
            catalogue.render_redirect_page(
                target=catalogue.relative_url(redirect.parent, target), release=release
            ),
            encoding="utf-8",
        )
    write_json(
        output / "release.json",
        {
            "release": release,
            "schema_version": 1,
            "page_count": result.page_count,
            "source_ref": ref,
            "aliases": aliases,
        },
    )
    print(f"{release}: {result.page_count} pages", flush=True)


def pack_reference_index(output):
    """Keep API lookup small across decades of repeated declaration tables.

    DocSprout ranks individual terms. Index the vocabulary of very large
    generated declarations once per page, retaining full text in the page.
    """
    index = output / "search-index.json"
    data = json.loads(index.read_text(encoding="utf-8"))
    for page in data["entries"]:
        if len(page["text"]) > 90000:
            text = page["text"]
            page["text"] = text[:600] + " " + " ".join(dict.fromkeys(text.split()))
            for section in page.get("sections", []):
                section["text"] = section["text"][:240]
    compact = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    index.write_text(compact, encoding="utf-8")
    (output / "assets/search-data.js").write_text(
        "document.currentScript.searchData=" + compact + ";\n", encoding="utf-8"
    )


def share_downloads(output):
    """Store identical reference JSON and example sources once across versions."""
    downloads = output / "assets/content/downloads"
    shared = output.parent / "downloads"
    mapping = {}
    for path in sorted(downloads.rglob("*")):
        if not path.is_file():
            continue
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        dest = shared / digest / path.name
        dest.parent.mkdir(exist_ok=True, parents=True)
        os.replace(path, dest)
        mapping[path.relative_to(output).as_posix()] = dest
    for page in output.rglob("*.html"):

        def replace_link(match, page=page):
            dest = mapping[html.unescape(match[2])]
            return (
                match[1] + html.escape(catalogue.relative_url(page.parent, dest)) + '"'
            )

        body = page.read_text(encoding="utf-8")
        if "assets/content/downloads/" in body:
            body = re.sub(
                r'((?:href|src)=")(?:\.\./)*(assets/content/downloads/[^"]+)"',
                replace_link,
                body,
            )
            page.write_text(body, encoding="utf-8")


def validate_source(row, preview, manifest):
    release, ref = row["release"], row["source_ref"]
    if not re.fullmatch(r"[0-9]+(?:\.[0-9]+){2}(?:-rc\.[0-9]+)?", release):
        raise ValueError(f"Invalid release path: {release}")
    # A candidate branch identifies the local preview only. Never archive it.
    if (
        preview
        and release == manifest["current"]
        and manifest["release_state"] == "candidate"
        and ref == "release/" + release
    ):
        return
    if ref not in ("v" + release, "V" + release, "v." + release) and not re.fullmatch(
        "[0-9a-f]{40}", ref
    ):
        raise ValueError(f"Expected a release tag or commit: {ref}")


def build_release(site, preview, row):
    validate_source(row, preview, MANIFEST)
    release, ref = row["release"], row["source_ref"]
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp)
        snapshot = base / "snapshot"
        if preview and release == MANIFEST["current"]:
            snapshot = ROOT
        else:
            archive = base / "source.zip"
            subprocess.run(
                ["git", "archive", "--format=zip", "-0", "-o", archive, ref],
                cwd=ROOT,
                check=True,
            )
            with ZipFile(archive) as zipped:
                zipped.extractall(snapshot)
        publish(snapshot, base / "stage", site / release, release, ref)
    pack_reference_index(site / release)
    share_downloads(site / release)


def main():
    import docsprout

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--site-root", type=Path, default=Path("site"))
    parser.add_argument("--offline-dir", type=Path, default=Path("artifacts"))
    parser.add_argument(
        "--preview", action="store_true", help="Use checkout content for current"
    )
    args = parser.parse_args()
    if docsprout.__version__ != "1.22.0":
        parser.error("Install tools/docs-requirements.txt")
    site = args.site_root.resolve()
    if site.exists() and any(site.iterdir()):
        parser.error("Use a new or empty --site-root to avoid mixing releases")
    site.mkdir(parents=True, exist_ok=True)
    current = MANIFEST["current"]
    with ProcessPoolExecutor(max_workers=3) as pool:
        list(pool.map(partial(build_release, site, args.preview), MANIFEST["versions"]))
    catalogue.write_site_index(site, MANIFEST)
    write_json(site / "versions.json", MANIFEST)
    archive = args.offline_dir / f"{PROJECT}-docs-{current}.zip"
    catalogue.write_offline_archive(site, archive, current)


if __name__ == "__main__":
    main()
