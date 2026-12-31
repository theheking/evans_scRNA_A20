"""Turn a knitted R Markdown report (HTML) into a notebook page, so the website shows each notebook once:
text, code (folded) and the figures and tables it produced, in order."""
import html
import json
import re

from bs4 import BeautifulSoup, NavigableString

NOISE = re.compile(r'^\s*(Warning|Loading required|Attaching|The following object|package .* was built|Registered S3|'
                   r'conversion failure|`geom_|Removed \d+ rows|Consider using|This warning is displayed|generated\.|'
                   r'Joining with|Using .* as id variables|Scale for|Rasterizing|Saving \d)', re.I)
MAX_ROWS = 10


def _inline(node):
    """Inline HTML -> markdown."""
    out = []
    for c in node.children:
        if isinstance(c, NavigableString):
            for k, part in enumerate(re.split(r'\\\((.+?)\\\)', str(c))):   # \( ... \) is inline maths
                out.append(f'${part.strip()}$' if k % 2 else re.sub(r'([*_\\`<>\[\]])', r'\\\1', part))
        elif c.name == 'code':
            out.append(f'`{c.get_text()}`')
        elif c.name in ('strong', 'b'):
            out.append(f'**{_inline(c).strip()}**')
        elif c.name in ('em', 'i'):
            out.append(f'*{_inline(c).strip()}*')
        elif c.name == 'a' and c.get('href', '').startswith('http'):
            out.append(f'[{_inline(c)}]({c["href"]})')
        elif c.name == 'span' and 'math' in (c.get('class') or []):
            out.append('$' + re.sub(r'^\\[(\[]|\\[)\]]$', '', c.get_text().strip()).strip() + '$')
        elif c.name == 'br':
            out.append('  \n')
        elif c.name != 'img':
            out.append(_inline(c))
    return ''.join(out)


def _list(node, depth=0):
    lines = []
    for i, li in enumerate(node.find_all('li', recursive=False), 1):
        nested = li.find_all(['ul', 'ol'], recursive=False)
        for n in nested:
            n.extract()
        mark = f'{i}.' if node.name == 'ol' else '-'
        lines.append('    ' * depth + f'{mark} ' + ' '.join(_inline(li).split()))
        for n in nested:
            lines += _list(n, depth + 1)
    return lines


def _paged_table(node):
    d = json.loads(node.find(attrs={'data-pagedtable-source': True}).string)
    names = [str(c['name'][0] if isinstance(c['name'], list) else c['name']) for c in d['columns']]
    heads = [(c.get('label') or [''])[0] if isinstance(c.get('label'), list) else c.get('label', '') for c in d['columns']]
    rows = d['data']
    cell = lambda v: '' if v is None else html.escape(str(v))
    t = '<table><thead><tr>' + ''.join(f'<th>{cell(h)}</th>' for h in heads) + '</tr></thead><tbody>'
    t += ''.join('<tr>' + ''.join(f'<td>{cell(r.get(n))}</td>' for n in names) + '</tr>' for r in rows[:MAX_ROWS])
    note = f'<p>First {MAX_ROWS} of {len(rows)} rows</p>' if len(rows) > MAX_ROWS else ''
    return t + '</tbody></table>' + note


def _printed(text):
    """Printed output without R start-up messages and warnings."""
    lines = [re.sub(r'^## ?', '', l) for l in text.rstrip('\n').split('\n')]
    keep, skipping = [], False
    for l in lines:
        if NOISE.match(l):
            skipping = True
        elif skipping and (l.startswith('  ') or not l.strip()):
            continue
        else:
            skipping = False
            keep.append(l)
    return '\n'.join(keep).strip('\n')


def report_to_cells(path):
    """Cells (markdown, code, outputs) of a knitted report, in reading order."""
    soup = BeautifulSoup(open(path, encoding='utf-8').read(), 'html.parser')
    main = soup.select_one('div.toc-content') or soup.select_one('div.main-container') or soup.body
    cells = []

    def md(src):
        if src.strip():
            cells.append({'cell_type': 'markdown', 'metadata': {}, 'source': src})

    def output(o):
        if not cells or cells[-1]['cell_type'] != 'code':
            cells.append({'cell_type': 'code', 'metadata': {}, 'execution_count': None, 'outputs': [], 'source': ''})
        cells[-1]['outputs'].append(o)

    def image(img):
        m = re.match(r'data:image/(png|jpeg);base64,(.*)', img.get('src', ''), flags=re.S)
        if m:
            kind = f'image/{m[1]}'
            meta = {kind: {'width': int(img['width'])}} if str(img.get('width', '')).isdigit() else {}
            output({'output_type': 'display_data', 'data': {kind: m[2]}, 'metadata': meta})

    def walk(node):
        for c in node.children:
            if isinstance(c, NavigableString):
                continue
            cls = c.get('class') or []
            if c.get('id') in ('header', 'TOC') or c.name in ('script', 'style', 'button'):
                continue
            if c.has_attr('data-pagedtable'):
                output({'output_type': 'display_data', 'data': {'text/html': _paged_table(c)}, 'metadata': {}})
            elif re.fullmatch(r'h[1-6]', c.name or ''):
                md('#' * min(int(c.name[1]) + 1, 6) + ' ' + _inline(c).strip())
            elif c.name == 'pre':
                text = c.get_text()
                if any(k in cls for k in ('r', 'python', 'bash')):
                    cells.append({'cell_type': 'code', 'metadata': {}, 'execution_count': None, 'outputs': [],
                                  'source': text.rstrip('\n')})
                else:
                    text = _printed(text)
                    if text:
                        output({'output_type': 'stream', 'name': 'stdout', 'text': text + '\n'})
            elif c.name == 'table':
                output({'output_type': 'display_data', 'data': {'text/html': str(c)}, 'metadata': {}})
            elif c.name in ('ul', 'ol'):
                md('\n'.join(_list(c)))
            elif c.name == 'p':
                for img in c.find_all('img'):
                    image(img)
                md(_inline(c))
            elif c.name == 'img':
                image(c)
            elif c.name in ('div', 'section', 'blockquote', 'figure'):
                walk(c)

    walk(main)
    # merge runs of code without output, so a figure follows one code block rather than many small ones
    merged = []
    for c in cells:
        p = merged[-1] if merged else None
        if p and c['cell_type'] == 'code' == p['cell_type'] and not p['outputs']:
            p['source'] = (p['source'] + '\n' + c['source']).strip('\n')
            p['outputs'] = c['outputs']
        else:
            merged.append(c)
    return merged
