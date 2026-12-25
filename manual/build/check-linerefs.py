#!/usr/bin/env python3
# --------------------------------------------------------------------------- #
#                              check-linerefs.py                              #
#                                                                             #
# Checks the links of the manual to source lines,                             #
# [`File.h:a-b`](.../-/blob/develop/<path>#La-b), against origin/develop of   #
# the submodules. For each link it finds the last commit of the umbrella that #
# wrote its line, and takes the file of the submodule as it was then, on its  #
# develop of that day and on the gitlink of the umbrella, which may lag       #
# behind it; if the two disagree, the one whose range holds the identifiers   #
# quoted in the sentence of the link (or else in its paragraph) wins, and if  #
# none does, the link is SAME if one finds it in place and AMBIGUOUS          #
# otherwise. The range a-b is mapped onto origin/develop with a line diff:    #
# SAME if it has not moved, MOVED with the new range if its lines are still   #
# there unchanged, CHECK if they have changed and the new range is a guess,   #
# GONE if the file or the lines are no more. A link whose line does not come  #
# from a line of HEAD holding it (found by a line diff of the two, so that    #
# another line with the same link is not taken for it), as one rewritten by   #
# --apply and not committed yet, is taken as written against origin/develop,  #
# so that a second run changes nothing. With --apply the MOVED links are      #
# rewritten in place, and so is a label whose range is not that of its link;  #
# the CHECK, GONE and AMBIGUOUS ones are left to be fixed by hand. Run it     #
# from the root of the umbrella, after a fetch of the submodules. It exits    #
# with 1 if a link is not SAME. --self-test checks on a repository of its     #
# own, whose gitlink lags behind develop, that a first run with --apply moves #
# only the links it can place and that a second one changes nothing, also     #
# with two identical links.                                                   #
#                                                                             #
# Usage: python3 manual/build/check-linerefs.py [--apply] [chapter.md ...]    #
#        python3 manual/build/check-linerefs.py --self-test                   #
# --------------------------------------------------------------------------- #

import contextlib
import difflib
import glob
import io
import os
import re
import subprocess
import sys
import tempfile

LINK = re.compile(r'\[`([^`]*)`\]\((https://gitlab\.com/smspp/([a-z0-9]+)/'
                  r'-/blob/develop/([^#)]+)#L(\d+)(?:-(\d+))?)\)')
LABEL = re.compile(r':(\d+(?:-\d+)?)$')
IDENT = re.compile(r'`"?(?:[\w~<>]*::)*(~?[A-Za-z_]\w*)')
END = re.compile(r'[.!?][)\]]*(?=\s|$)')


def git(repo, *args):
    r = subprocess.run(['git', '-C', repo] + list(args), capture_output=True,
                       text=True, errors='replace')
    return r.stdout if r.returncode == 0 else None


def submodules():
    """The path of each submodule, by the name of its repository."""
    out = git('.', 'config', '-f', '.gitmodules', '--get-regexp',
              r'submodule\..*\.(path|url)') or ''
    path, url = {}, {}
    for line in out.splitlines():
        key, value = line.split(' ', 1)
        name = key.split('.', 1)[1].rsplit('.', 1)[0]
        (path if key.endswith('.path') else url)[name] = value
    return {os.path.basename(url[n]).removesuffix('.git').lower(): path[n]
            for n in path if n in url}


CACHE = {}


def lines(sub, rev, path):
    if (sub, rev, path) not in CACHE:
        out = git(sub, 'show', f'{rev}:{path}')
        CACHE[(sub, rev, path)] = None if out is None else out.split('\n')
    return CACHE[(sub, rev, path)]


def head_line(md, n, link):
    """The line of HEAD:md that the line n of the working tree comes from,
    if it holds link: the same line if the diff of the two leaves it equal,
    else the nearest one holding link among the lines of HEAD it replaces,
    so that another line with the same link is never taken for it."""
    if ('HEAD', md) not in CACHE:
        out = git('.', 'show', f'HEAD:./{md}')
        head = [] if out is None else out.split('\n')
        work = open(md, encoding='utf-8').read().split('\n')
        sm = difflib.SequenceMatcher(None, head, work, autojunk=False)
        CACHE[('HEAD', md)] = (head, sm.get_opcodes())
    head, ops = CACHE[('HEAD', md)]
    for tag, i1, i2, j1, j2 in ops:
        if j1 < n <= j2:
            at = i1 + n - 1 - j1
            if tag == 'equal':
                return at + 1 if link in head[at] else None
            if tag == 'insert':
                return None
            near = [i for i in range(i1, i2) if link in head[i]]
            return min(near, key=lambda i: abs(i - at)) + 1 if near \
                else None
    return None


def linemap(old, new):
    """old line -> new line, for the lines that the diff leaves equal."""
    mp = {}
    sm = difflib.SequenceMatcher(None, old, new, autojunk=False)
    for tag, i1, i2, j1, _ in sm.get_opcodes():
        if tag == 'equal':
            for t in range(i2 - i1):
                mp[i1 + t + 1] = j1 + t + 1
    return mp


def near(mp, a, step):
    """a mapped, or the nearest mapped line in the direction step."""
    for d in range(40):
        if a + d * step in mp:
            return mp[a + d * step], d
    return None, None


def has(seg, x):
    """Whether seg holds the identifier x as a whole word."""
    return re.search(r'(?<!\w)' + re.escape(x) + r'(?!\w)', seg) is not None


def follow(old, new, a, b):
    """The status of the range a-b of old mapped onto new."""
    mp = linemap(old, new)
    na, da = near(mp, a, +1)
    nb, db = near(mp, b, -1)
    if na is None or nb is None or nb < na:
        return 'GONE', None
    if (na, nb) == (a, b) and not (da or db):
        return 'SAME', None
    return ('CHECK' if da or db else 'MOVED'), (na, nb)


def check(subs, md, n, m, tiers):
    """The status of the link m, its new range if it has moved, and the
    candidate ranges if it is AMBIGUOUS; tiers are the sets of
    identifiers of its sentence and of its paragraph."""
    repo, path = m.group(3), m.group(4)
    a = int(m.group(5))
    b = int(m.group(6) or a)
    sub = subs.get(repo)
    new = lines(sub, 'origin/develop', path) if sub else None
    if new is None:
        return 'GONE', None, None
    # a link that HEAD does not hold has been written on the file as it is
    # on origin/develop, by hand or by --apply
    h = head_line(md, n, m.group(0))
    if h is None:
        return ('SAME' if b <= len(new) else 'GONE'), None, None
    # the last commit of the umbrella that wrote the line of the link
    log = (git('.', 'blame', '--porcelain', '-L', f'{h},{h}', 'HEAD', '--',
               md) or '').split()[:1]
    if not log:
        return 'CHECK', None, None
    # the link may have been written on develop of that day or on the
    # gitlink of the umbrella, which may lag behind it
    revs = []
    date = (git('.', 'show', '-s', '--format=%cI', log[0]) or '').strip()
    r = git(sub, 'rev-list', '-1', f'--before={date}', 'origin/develop')
    if r:
        revs.append(r.strip())
    for c in (log[0], log[0] + '^'):
        t = git('.', 'ls-tree', c, sub)
        if t:
            revs.append(t.split()[2])
    # the outcome of each candidate, with the lines of its range
    seen = {}
    for rev in dict.fromkeys(revs):
        old = lines(sub, rev, path)
        if old is None or b > len(old):
            continue
        out = follow(old, new, a, b)
        seen.setdefault(out, []).append('\n'.join(old[a - 1:b]))
    if not seen:
        return 'CHECK', None, None
    if len(seen) == 1:
        return next(iter(seen)) + (None,)
    # the candidates disagree: the one whose range holds the identifiers
    # of the sentence of the link, or else of its paragraph, wins if it
    # holds all those that the others hold and at least one more
    for names in tiers:
        hit = {o: {x for x in names if any(has(s, x) for s in segs)}
               for o, segs in seen.items()}
        if not any(hit.values()):
            continue
        for o, h in hit.items():
            if all(h > k for p, k in hit.items() if p != o):
                return o + (None,)
        break
    # nothing tells them apart: the link is left where it is if one of
    # them finds it there, and it is not moved otherwise
    if ('SAME', None) in seen:
        return 'SAME', None, None
    alt = sorted(f'{o[1][0]}-{o[1][1]}' if o[1] else f'{a}-{b}'
                 for o in seen)
    return 'AMBIGUOUS', None, alt


def identifiers(text, stem):
    """The identifiers quoted in text, but those of the labels of links
    and the name of the file of the link, which say nothing on its
    lines."""
    return {i.group(1) for i in IDENT.finditer(LINK.sub(' ', text))} \
        - {stem}


def paragraph(text, n):
    """The lines of the paragraph of the line n, and its first line."""
    i = n - 1
    while i > 0 and text[i - 1].strip():
        i -= 1
    j = n
    while j < len(text) and text[j].strip():
        j += 1
    return text[i:j], i + 1


def sentence(par, s, e):
    """The sentence of par that holds the span s-e."""
    st = [x.end() for x in END.finditer(par, 0, s)]
    m = END.search(par, e)
    return par[st[-1] if st else 0:m.end() if m else len(par)]


def main(argv):
    if '--self-test' in argv:
        return self_test()
    apply = '--apply' in argv
    files = [f for f in argv if f != '--apply'] or \
        sorted(glob.glob('manual/chapters/*.md'))
    subs, counts = submodules(), {}
    for md in files:
        text = open(md, encoding='utf-8').read().split('\n')
        for n, line in enumerate(text, 1):
            if not LINK.search(line):
                continue
            par, first = paragraph(text, n)
            off = sum(len(x) + 1 for x in par[:n - first])
            par = ' '.join(par)

            def fix(m):
                stem = os.path.splitext(os.path.basename(m.group(4)))[0]
                tiers = (identifiers(sentence(par, off + m.start(),
                                              off + m.end()), stem),
                         identifiers(par, stem))
                status, new, alt = check(subs, md, n, m, tiers)
                a, b = m.group(5), m.group(6) or m.group(5)
                old = f'{a}-{b}' if m.group(6) else a
                lab = LABEL.search(m.group(1))
                if status == 'SAME' and lab and lab.group(1) != old:
                    # the label does not say the range of its link
                    status, new = 'LABEL', (int(a), int(b))
                counts[status] = counts.get(status, 0) + 1
                if status != 'SAME':
                    print(f'{status:5} {md}:{n} {m.group(4)}:{a}-{b}'
                          + (f' -> {new[0]}-{new[1]}' if new else '')
                          + (' -> ' + ' or '.join(alt) if alt else ''))
                if not (apply and status in ('MOVED', 'LABEL')):
                    return m.group(0)
                rng = f'{new[0]}-{new[1]}' if new[0] != new[1] \
                    else f'{new[0]}'
                label = m.group(1)
                if lab:
                    label = label[:lab.start(1)] + rng
                url = m.group(2).rsplit('#L', 1)[0] + '#L' + rng
                return f'[`{label}`]({url})'

            text[n - 1] = LINK.sub(fix, line)
        if apply:
            open(md, 'w', encoding='utf-8').write('\n'.join(text))
    print(', '.join(f'{k} {v}' for k, v in sorted(counts.items())))
    return 0 if set(counts) <= {'SAME'} else 1


def self_test():
    """Two runs with --apply on a repository of its own, whose gitlink lags
    behind develop: the first moves onto the lines of develop the link
    whose file has not changed in between, and the one whose sentence
    quotes an identifier that only develop of that day holds in its
    range, not the one whose identifier both hold, which is AMBIGUOUS;
    the second run changes nothing, although two lines then hold the same
    link, of which only one is in HEAD."""
    root = tempfile.mkdtemp()
    env = dict(os.environ, GIT_AUTHOR_NAME='t', GIT_AUTHOR_EMAIL='t@t',
               GIT_COMMITTER_NAME='t', GIT_COMMITTER_EMAIL='t@t')

    def run(cwd, date, *args):
        e = dict(env, GIT_AUTHOR_DATE=date, GIT_COMMITTER_DATE=date)
        return subprocess.run(['git', '-C', cwd] + list(args), env=e,
                              check=True, capture_output=True,
                              text=True).stdout

    sub = os.path.join(root, 'foo')
    os.makedirs(os.path.join(sub, 'include'))
    body = [f'line {i}' for i in range(1, 21)]
    g = [f'g{i}' for i in range(1, 21)]
    g[2], g[4], g[7], g[9] = 'void foo();', 'int baz;', 'class G;', \
        'int baz;'
    run(sub, '2026-01-01T00:00:00', 'init', '-q', '-b', 'develop')
    gitlink = None
    # F.h moves after the commit of the umbrella; G.h moves on develop
    # before it, which the gitlink does not see, and after it
    for date, f, gg in (('2026-01-01T00:00:00', body, g),
                        ('2026-01-02T00:00:00', body, ['n'] * 5 + g),
                        ('2026-01-03T00:00:00', ['new'] * 5 + body,
                         ['m'] * 7 + g)):
        for name, text in (('F.h', f), ('G.h', gg)):
            with open(os.path.join(sub, 'include', name), 'w') as fh:
                fh.write('\n'.join(text) + '\n')
        run(sub, date, 'add', '.')
        run(sub, date, 'commit', '-q', '-m', 'F.h and G.h')
        gitlink = gitlink or run(sub, date, 'rev-parse', 'HEAD').strip()
    run(sub, '2026-01-03T00:00:00', 'update-ref',
        'refs/remotes/origin/develop', 'develop')
    md = os.path.join('manual', 'chapters', 'x.md')
    os.makedirs(os.path.join(root, 'manual', 'chapters'))
    with open(os.path.join(root, '.gitmodules'), 'w') as f:
        f.write('[submodule "foo"]\n\tpath = foo\n'
                '\turl = ../foo.git\n')
    url = 'https://gitlab.com/smspp/foo/-/blob/develop/include/'
    with open(os.path.join(root, md), 'w') as f:
        f.write(f'`line` is in ([`F.h:3-4`]({url}F.h#L3-4)).\n\n'
                '`foo` is declared\non a line\nof the header\n'
                f'that the link\npoints to ([`G.h:8`]({url}G.h#L8)).\n\n'
                f'`baz` is in ([`G.h:10`]({url}G.h#L10)).\n')
    run(root, '2026-01-02T12:00:00', 'init', '-q', '-b', 'develop')
    run(root, '2026-01-02T12:00:00', 'add', '.gitmodules', md)
    run(root, '2026-01-02T12:00:00', 'update-index', '--add',
        '--cacheinfo', f'160000,{gitlink},foo')
    run(root, '2026-01-02T12:00:00', 'commit', '-q', '-m', 'x')
    here = os.getcwd()
    os.chdir(root)
    try:
        texts, outs = [], []
        for _ in range(2):
            CACHE.clear()
            with contextlib.redirect_stdout(io.StringIO()) as out:
                main(['--apply', md])
            print(out.getvalue(), end='')
            texts.append(open(md, encoding='utf-8').read())
            outs.append(out.getvalue())
    finally:
        os.chdir(here)
        subprocess.run(['rm', '-rf', root])
    ok = '#L8-9' in texts[0] and 'F.h:8-9' in texts[0] \
        and 'G.h:10`' in texts[0] and 'G.h#L10)' in texts[0] \
        and texts[0].count('G.h:10`') == 2 \
        and texts[0].count('G.h#L10)') == 2 and texts[1] == texts[0] \
        and all('AMBIGUOUS manual/chapters/x.md:9 ' in o for o in outs) \
        and 'x.md:7' not in outs[1]
    print('self-test', 'OK' if ok else 'KO')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
