# --------------------------------------------------------------------------- #
#                                 hooks.py                                    #
#                                                                             #
# The hooks of MkDocs for the web site of the manual. Before the Markdown of  #
# a page is converted, (i) each displayed formula between two lines $$ gets   #
# a blank line before and after, so that pymdownx.arithmatex takes it as a    #
# block and hands it to KaTeX untouched (Pandoc, which builds the PDF, also   #
# takes a display inside a paragraph, and the Markdown of MkDocs would read   #
# \{, * and _ in it), and (ii) the name of a file or folder of the project    #
# written as code and not yet within a link, e.g., `SMS++/include/Block.h`,   #
# becomes a link to it in the GitLab repository of its submodule, as          #
# build/source-links.lua does in the PDF. The files are those that git        #
# tracks under SMSPP_ROOT (by default the umbrella of this file), with the    #
# submodules checked out, and (iii) each figure ![caption](x.svg) is written  #
# twice, as x.svg#only-light and as its dark variant x-dark.svg#only-dark     #
# [see svg-dark.py], of which Material shows the one of the theme (the id and #
# the other attributes stay with the first one). Before all that, (iv) a     #
# line <!-- include: <file> --> of an appendix becomes the page in that file  #
# of the umbrella, and a link of any page to it goes to the appendix, as      #
# build/include.lua does in the PDF, where the comments of the filter say how #
# it is fitted into its appendix.                                             #
# --------------------------------------------------------------------------- #

import os
import re
import subprocess

REPO = 'https://gitlab.com/smspp/smspp-project'  # the umbrella repository
BRANCH = 'develop'                               # the branch published
ROOT = os.environ.get('SMSPP_ROOT') or os.path.dirname(os.path.dirname(
    os.path.dirname(os.path.abspath(__file__))))
SPAN = re.compile(r'(?<!`)`([A-Za-z0-9_.+][A-Za-z0-9_.+/-]*)`(?!`)')
LINK = re.compile(r'\[(?:[^\[\]]|\[[^\]]*\])*\]\([^)]*\)')
FIGURE = re.compile(r'!\[((?:[^\[\]]|\[[^\]]*\])*)\]\(((?!https?:)[^()\s]+)'
                    r'\.svg\)(\{[^{}]*\})?')
INCLUDE = re.compile(r'^<!--\s*include:\s*(\S+)\s*-->$', re.M)
LINKTO = re.compile(r'\]\(([^()\s]+)\)')
_tracked, _repos, _appendices = None, None, None


def repositories():
    """the folder of each submodule on GitLab -> the URL of its repository"""
    global _repos
    if _repos is None:
        _repos = {'': REPO}
        path = None
        try:
            lines = open(os.path.join(ROOT, '.gitmodules')).read().split('\n')
        except OSError:
            lines = []
        for line in lines:
            k, _, v = line.strip().partition(' = ')
            if k == 'path':
                path = v
            elif k == 'url' and path:
                url = v[:-4] if v.endswith('.git') else v
                if url.startswith('../'):
                    url = REPO.rsplit('/', 1)[0] + url[2:]
                if url.startswith('https://gitlab.com/'):
                    _repos[path] = url
    return _repos


def tracked():
    """the files that git tracks in the umbrella and in its submodules"""
    global _tracked
    if _tracked is None:
        try:
            _tracked = set(subprocess.run(
                ['git', '-C', ROOT, 'ls-files', '--recurse-submodules'],
                capture_output=True, text=True, check=True).stdout.split())
        except (OSError, subprocess.CalledProcessError):
            _tracked = set()
    return _tracked


def source_url(path):
    """the GitLab URL of a file or folder of the project, or None"""
    if '/' not in path or '..' in path or path.startswith('/'):
        return None
    name = path.rstrip('/')
    if name in tracked():
        kind = 'blob'
    elif any(f.startswith(name + '/') for f in tracked()):
        kind = 'tree'
    else:
        return None
    sub = max((s for s in repositories()
               if s == '' or name == s or name.startswith(s + '/')), key=len)
    rest = name[len(sub):].lstrip('/')
    url = f'{repositories()[sub]}/-/{kind}/{BRANCH}'
    return f'{url}/{rest}' if rest else url


def link_sources(line):
    def repl(m):
        url = source_url(m.group(1))
        return f'[`{m.group(1)}`]({url})' if url else m.group(0)
    out, last = [], 0
    for m in LINK.finditer(line):  # the names already within a link stay
        out += [SPAN.sub(repl, line[last:m.start()]), m.group(0)]
        last = m.end()
    return ''.join(out) + SPAN.sub(repl, line[last:])


def double_figure(m):
    alt, path, attrs = m.group(1), m.group(2), m.group(3) or ''
    rest = ' '.join(a for a in attrs[1:-1].split() if not a.startswith('#'))
    return (f'![{alt}]({path}.svg#only-light){attrs}'
            f'![{alt}]({path}-dark.svg#only-dark)'
            + (f'{{{rest}}}' if rest else ''))


def slug(title):
    """the anchor of a heading on GitLab"""
    s = re.sub(r'[^\w\- ]', '', title.strip().lower())
    return re.sub(r'-+', '-', s.replace(' ', '-'))


def lines(path, text=None):
    """the lines of the file path of the umbrella (or of its text), each
    with whether it is out of the code blocks"""
    out, fence = [], None
    if text is None:
        text = open(os.path.join(ROOT, path)).read()
    for line in text.split('\n'):
        m = re.match(r'(`{3,}|~{3,})', line.strip())
        if fence or m:
            if fence and m and line.strip().startswith(fence):
                fence = None
            elif not fence:
                fence = m.group(1)
            out.append((line, False))
        else:
            out.append((line, True))
    return out


def appendices():
    """the pages included in the appendices: the file of each in the
    umbrella -> (the file of the chapter, the ids, the headings), where the
    ids map each anchor that GitLab gives a heading of the page, and the
    empty anchor of the page itself, to the id of the heading in the
    appendix, and the headings map the number of the line of each to its
    level and its title in the appendix [see build/include.lua]"""
    global _appendices
    if _appendices is None:
        _appendices = {}
        chapters = os.path.join(ROOT, 'manual', 'chapters')
        for name in sorted(os.listdir(chapters)):
            text = open(os.path.join(chapters, name)).read()
            app = re.search(r'^# .*\{#app-([A-Z])\}', text, re.M)
            if not app:
                continue
            letter, used, n = app.group(1), set(), 0
            for path in INCLUDE.findall(text):
                ids, heads, seen = {'': f'app-{letter}'}, {}, set()
                body = lines(path)
                shift = any(p and l.startswith('# ') for l, p in body)
                for j, (line, prose) in enumerate(body):
                    h = re.match(r'^(#{1,6}) (.*)$', line) if prose else None
                    if not h:
                        continue
                    a, k = slug(h.group(2)), 1
                    while (a if k == 1 else f'{a}-{k - 1}') in seen:
                        k += 1
                    a = a if k == 1 else f'{a}-{k - 1}'
                    seen.add(a)
                    i, k = f'{letter}-{a}', 1
                    while i in used:
                        i, k = f'{letter}-{a}-{k}', k + 1
                    used.add(i)
                    ids[a] = i
                    level, title = len(h.group(1)) + shift, h.group(2)
                    if level == 2:
                        n += 1
                        title = f'{letter}.{n} {title}'
                    if level == 2 and shift:
                        ids[''] = i
                    heads[j] = (level, f'{title} {{#{i}}}')
                _appendices[path] = (name, ids, heads)
    return _appendices


def resolve(base, target):
    """the file of the umbrella and the anchor of the link target written
    in the file base of the umbrella, or None if it is not relative"""
    if re.match(r'^([a-z]+:|/)', target):
        return None
    path, _, anchor = target.partition('#')
    path = os.path.normpath(os.path.join(os.path.dirname(base), path)) \
        if path else base
    return path, anchor


def appendix_link(base, here, target):
    """the link target written in the file base of the umbrella, as written
    in the page here: one to a page included in an appendix goes to its
    heading in the appendix"""
    r = resolve(base, target)
    if r is None:
        return target
    path, anchor = r
    if path in appendices():
        name, ids, _ = appendices()[path]
        path = os.path.join('manual', 'chapters', name)
        anchor = ids.get(anchor, anchor)
    link = os.path.relpath(path, os.path.dirname(here))
    return link + (f'#{anchor}' if anchor else '')


def included(path, here):
    """the page in the file path of the umbrella, as a part of its appendix
    in the chapter here"""
    name, ids, heads = appendices()[path]
    out = []
    for j, (line, prose) in enumerate(lines(path)):
        if not prose:
            out.append(line)
        elif j in heads:
            out.append('#' * heads[j][0] + ' ' + heads[j][1])
        elif line.strip() != '[[_TOC_]]':
            if line.strip().startswith('|'):  # | within code, \| on GitLab
                line = line.replace('\\|', '|')
            out.append(LINKTO.sub(lambda m: '](' + appendix_link(
                path, here, m.group(1)) + ')', line))
    return '\n'.join(out)


def include_pages(markdown, page):
    """the pages included in the chapter, and the links to them from any
    page"""
    if not page:
        return markdown
    here = os.path.join('manual', page.file.src_uri)
    out = []
    for line, prose in lines(here, markdown):
        m = INCLUDE.match(line) if prose else None
        if m:
            out.append(included(m.group(1), here))
        else:
            out.append(LINKTO.sub(lambda m: '](' + appendix_link(
                here, here, m.group(1)) + ')', line) if prose else line)
    return '\n'.join(out)


def on_page_markdown(markdown, **kwargs):
    markdown = include_pages(markdown, kwargs.get('page'))
    markdown = FIGURE.sub(double_figure, markdown)
    out, fence, disp = [], None, False
    for line in markdown.split('\n'):
        s = line.strip()
        m = re.match(r'(`{3,}|~{3,})', s)
        if fence:
            out.append(line)
            if m and s.startswith(fence):
                fence = None
            continue
        if m:
            fence = m.group(1)
            out.append(line)
            continue
        if not disp and len(s) > 4 and s.startswith('$$') and \
           s.endswith('$$'):
            ind = line[:len(line) - len(line.lstrip())]
            if out and out[-1].strip():
                out.append(ind)
            out += [line, ind]
            continue
        if s == '$$':
            ind = line[:len(line) - len(line.lstrip())]
            if not disp:
                if out and out[-1].strip():
                    out.append(ind)
                out.append(line)
            else:
                out.append(line)
                out.append(ind)
            disp = not disp
            continue
        out.append(line if disp else link_sources(line))
    return '\n'.join(out)
