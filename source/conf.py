# Configuration file for the Sphinx documentation builder.
# https://www.sphinx-doc.org/en/master/usage/configuration.html

import glob
import json
import os
import re
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from report_pages import report_to_cells  # noqa: E402

# -- Project information -----------------------------------------------------
project = 'Familial Investigation into Evans Syndrome'
copyright = '2026, Helen King'
author = 'Helen King'

# -- General configuration ---------------------------------------------------
extensions = [
    'nbsphinx',
    'sphinx.ext.mathjax',
    'sphinx.ext.napoleon',
    'sphinx_copybutton',
]
templates_path = ['_templates']
exclude_patterns = ['_build', '**.ipynb_checkpoints']
nbsphinx_execute = 'never'
nbsphinx_allow_errors = True
nbsphinx_prompt_width = '0'

# -- Options for HTML output -------------------------------------------------
html_theme = 'sphinx_rtd_theme'
html_static_path = ['_static']
html_css_files = ['custom.css']
html_js_files = ['custom.js']

# -- Code pages ----------------------------------------------------------------
# Every script and notebook in pipeline/ and analysis/ gets its own page, generated at build time into
# source/code/<section>/ (git-ignored). Files are matched by the patterns below; the first match wins,
# so new files appear in the docs without editing this list.
REPO = 'https://github.com/theheking/evans_scRNA_A20/blob/main/'
SECTIONS = {
    'part1_cells': ['analysis/01_cells/*', 'analysis/shared/fig_umap.py'],
    'part2_tnfaip3': ['analysis/02_tnfaip3/*'],
    'part3_differential_expression': ['analysis/03_differential_expression/*'],
    'part4_spectra': ['analysis/04_spectra/*'],
    'part5_velocity': ['analysis/05_velocity/*'],
    'bash_scripts': ['bash/0[1-6]_*/*'],
    'pipeline': ['pipeline/0*'],
    'not_in_paper': ['analysis/06_not_in_paper/*', 'bash/07_not_in_paper/*'],
}
LANG = {'.sh': 'bash', '.py': 'python', '.R': 'r'}
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(HERE, 'code')
# Knitted notebooks (tools/render_reports.R) live in reports/<path>.html. A notebook with a report gets one page made
# from it (text, folded code, figures and tables); without one, the page shows the code only.
REPORTS = os.path.join(ROOT, 'reports')


def report_for(rel):
    """Path of the knitted report for a notebook, or None."""
    path = os.path.join(REPORTS, os.path.splitext(rel)[0] + '.html')
    return path if os.path.isfile(path) else None


def _title_and_link(rel, title=None, note=''):
    return [f'# {title or os.path.basename(rel)}\n', '\n', f'Source: [{rel}]({REPO}{rel})' + note + '\n']


def _nb(cells, lang):
    return {'cells': cells, 'nbformat': 4, 'nbformat_minor': 4,
            'metadata': {'kernelspec': {'name': 'ir' if lang == 'r' else 'python3',
                                        'display_name': 'R' if lang == 'r' else 'Python 3', 'language': lang},
                         'language_info': {'name': lang}}}


def _md(src):
    return {'cell_type': 'markdown', 'metadata': {}, 'source': src}


def _demote(lines):
    """Keep one page title: existing top-level headings become second-level."""
    return [('#' + l) if re.match(r'^# ', l) else l for l in lines]


def _code(src):
    return {'cell_type': 'code', 'metadata': {}, 'execution_count': None, 'outputs': [], 'source': src}


def rmd_to_ipynb(path, rel):
    """R Markdown -> notebook: prose becomes markdown cells, R chunks become code cells."""
    text = open(path, encoding='utf-8').read()
    m = re.match(r'---\n(.*?)\n---\n', text, flags=re.S)
    title = None
    if m:
        t = re.search(r'^title:\s*"?(.*?)"?\s*$', m.group(1), flags=re.M)
        title = t.group(1) if t else None
        text = text[m.end():]
    report = report_for(rel)
    if report:
        return _nb([_md(_title_and_link(rel, title))] + report_to_cells(report), 'r')
    cells = [_md(_title_and_link(rel, title, '. Code only: this notebook is not rendered for the website.'))]
    pos = 0
    for c in re.finditer(r'^```\{r[^}]*\}[ \t]*\n(.*?)^```[ \t]*$', text, flags=re.S | re.M):
        prose = re.sub(r'^\\newpage\s*$', '', text[pos:c.start()], flags=re.M).strip()
        if prose:
            cells.append(_md(_demote(prose.splitlines(True))))
        cells.append(_code(c.group(1).rstrip('\n').splitlines(True)))
        pos = c.end()
    tail = text[pos:].strip()
    if tail:
        cells.append(_md(_demote(tail.splitlines(True))))
    return _nb(cells, 'r')


def copy_ipynb(path, rel):
    nb = json.load(open(path, encoding='utf-8'))
    for c in nb['cells']:
        c.pop('id', None)
        if c['cell_type'] == 'code':
            c['outputs'], c['execution_count'] = [], None
        else:
            src = c['source'] if isinstance(c['source'], list) else c['source'].splitlines(True)
            c['source'] = _demote(src)
    nb['cells'].insert(0, _md(_title_and_link(rel)))
    nb['nbformat_minor'] = 4
    return nb


def script_page(rel):
    name = os.path.basename(rel)
    lang = LANG.get(os.path.splitext(rel)[1], 'text')
    depth = os.path.relpath(ROOT, os.path.join(OUT, 'x'))
    return (f'{name}\n{"=" * len(name)}\n\n'
            f'Source: `{rel} <{REPO}{rel}>`_\n\n'
            f'.. literalinclude:: {depth}/{rel}\n   :language: {lang}\n   :linenos:\n')


def generate_code_pages():
    shutil.rmtree(OUT, ignore_errors=True)
    seen = set()
    for section, patterns in SECTIONS.items():
        os.makedirs(os.path.join(OUT, section), exist_ok=True)
        n = 0  # page order follows the pattern order above (the toctree glob sorts by file name)
        for pat in patterns:
            for path in sorted(glob.glob(os.path.join(ROOT, pat))):
                rel = os.path.relpath(path, ROOT)
                if not os.path.isfile(path) or rel in seen or rel.endswith(('.md', '.rds', '.xlsx', '.html')):
                    continue
                seen.add(rel)
                n += 1
                base = f'{n:03d}_' + re.sub(r'[^A-Za-z0-9_.-]', '_', rel.replace('/', '__'))
                dst = os.path.join(OUT, section, os.path.splitext(base)[0])
                if rel.endswith('.Rmd'):
                    json.dump(rmd_to_ipynb(path, rel), open(dst + '.ipynb', 'w'), indent=1)
                elif rel.endswith('.ipynb'):
                    json.dump(copy_ipynb(path, rel), open(dst + '.ipynb', 'w'), indent=1)
                else:
                    open(dst + '.rst', 'w').write(script_page(rel))


generate_code_pages()

