# Maintaining the mathlib-fp manual

## Publishing with DocSprout 1.22.0

Use Python 3.13 and a full clone with all tags. In a virtual environment
at the repository root, run the following commands with a fresh output directory.

~~~sh
python -m pip install -r tools/docs-requirements.txt
python tools/publish_docs.py --site-root site --offline-dir artifacts
python tools/check_built_docs.py --site site
python -m http.server --directory site --bind 127.0.0.1 8000
~~~

Open [the local site](http://127.0.0.1:8000/). Choose **Style** to switch
between Classic, Paper, E-ink and Glassmorphic. On phones, open **Display**
first. **Mode** controls light, dark and system colours independently.

The publisher stages the catalogue in temporary native DocSprout layouts.
It reads Markdown from the refs in `docs/versions.json` and applies the
branding in `docs/docsprout.json` across all editions. Add `--preview` to use
the checkout for the edition under development. The ZIP and its SHA-256 file
in `artifacts/` cover the whole catalogue. Extract the ZIP before opening
`index.html` offline.

The older builder remains available for historical layout parsing, regression
tests and compatibility checks. Use `tools/publish_docs.py` for the Pages site.
