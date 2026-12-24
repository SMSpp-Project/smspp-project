#!/usr/bin/env python3
# --------------------------------------------------------------------------- #
#                              check-linerefs.py                              #
#                                                                             #
# Checks the links of the manual to source lines,                             #
# [`File.h:a-b`](.../-/blob/develop/<path>#La-b), against origin/develop of   #
# the submodules. For each link it finds the last commit of the umbrella that #
# wrote its line, takes the file of the submodule as it was then (its develop #
# of that day, or the gitlink of the umbrella if the range of develop holds   #
# none of the identifiers of the paragraph), and maps the range a-b onto      #
# origin/develop with a line diff: SAME if it has not moved, MOVED with the   #
# new range if its lines are still there unchanged, CHECK if they have        #
# changed and the new range is a guess, GONE if the file or the lines are no  #
# more. A link that HEAD does not hold, as one rewritten by --apply and not  #
# committed yet, is taken as written against origin/develop, so that a second #
# run changes nothing. With --apply the MOVED links are rewritten in place,   #
# and so is a label whose range is not that of its link; the CHECK and GONE   #
# ones are left to be fixed by hand. Run it from the root of the umbrella,    #
# after a fetch of the submodules. It exits with 1 if a link is not SAME.     #
# --self-test checks on a repository of its own that two runs with --apply    #
# give one change.                                                            #
#                                                                             #
# Usage: python3 manual/build/check-linerefs.py [--apply] [chapter.md ...]    #
#        python3 manual/build/check-linerefs.py --self-test                   #
# --------------------------------------------------------------------------- #

import difflib
import glob
import os
import re
import subprocess
import sys
import tempfile

LINK = re.compile(r'\[`([^`]*)`\]\((https://gitlab\.com/smspp/([a-z0-9]+)/'
                  r'-/blob/develop/([^#)]+)#L(\d+)(?:-(\d+))?)\)')
LABEL = re.compile(r':(\d+(?:-\d+)?)$')
IDENT = re.compile(r'`"?(?:[\w~<>]*::)*(~?[A-Za-z_]\w*)')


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
    """The line of HEAD:md that holds link, the nearest to n, if any."""
    if ('HEAD', md) not in CACHE:
        out = git('.', 'show', f'HEAD:./{md}')
        CACHE[('HEAD', md)] = [] if out is None else out.split('\n')
    at = [i for i, x in enumerate(CACHE[('HEAD', md)], 1) if link in x]
    return min(at, key=lambda i: abs(i - n)) if at else None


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


def check(subs, md, n, m, ctx):
    """The status of the link m, and its new range if it has moved."""
    repo, path = m.group(3), m.group(4)
    a = int(m.group(5))
    b = int(m.group(6) or a)
    sub = subs.get(repo)
    new = lines(sub, 'origin/develop', path) if sub else None
    if new is None:
        return 'GONE', None
    names = {i.group(1) for i in IDENT.finditer(ctx)}
    # a link that HEAD does not hold has been written on the file as it is
    # on origin/develop, by hand or by --apply
    h = head_line(md, n, m.group(0))
    if h is None:
        return ('SAME', None) if b <= len(new) else ('GONE', None)
    # the last commit of the umbrella that wrote the line of the link
    log = (git('.', 'blame', '--porcelain', '-L', f'{h},{h}', 'HEAD', '--',
               md) or '').split()[:1]
    if not log:
        return 'CHECK', None
    # the link points to develop, so develop of that day comes first, and
    # the gitlink, which may lag behind it, is taken only if the range of
    # develop holds none of the identifiers of the paragraph
    revs = []
    date = (git('.', 'show', '-s', '--format=%cI', log[0]) or '').strip()
    r = git(sub, 'rev-list', '-1', f'--before={date}', 'origin/develop')
    if r:
        revs.append(r.strip())
    for c in (log[0], log[0] + '^'):
        t = git('.', 'ls-tree', c, sub)
        if t:
            revs.append(t.split()[2])
    best = None
    for rev in dict.fromkeys(revs):
        old = lines(sub, rev, path)
        if old is None or b > len(old):
            continue
        if best is None:
            best = old
        if any(x in '\n'.join(old[a - 1:b]) for x in names):
            best = old
            break
    if best is None:
        return 'CHECK', None
    mp = linemap(best, new)
    na, da = near(mp, a, +1)
    nb, db = near(mp, b, -1)
    if na is None or nb is None or nb < na:
        return 'GONE', None
    if (na, nb) == (a, b) and not (da or db):
        return 'SAME', None
    return ('CHECK' if da or db else 'MOVED'), (na, nb)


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
            ctx = ' '.join(text[max(0, n - 4):n])

            def fix(m):
                status, new = check(subs, md, n, m, ctx)
                a, b = m.group(5), m.group(6) or m.group(5)
                old = f'{a}-{b}' if m.group(6) else a
                lab = LABEL.search(m.group(1))
                if status == 'SAME' and lab and lab.group(1) != old:
                    # the label does not say the range of its link
                    status, new = 'LABEL', (int(a), int(b))
                counts[status] = counts.get(status, 0) + 1
                if status != 'SAME':
                    print(f'{status:5} {md}:{n} {m.group(4)}:{a}-{b}'
                          + (f' -> {new[0]}-{new[1]}' if new else ''))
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
    """Two runs with --apply on a repository of its own: the first moves
    the link onto the lines of develop, the second changes nothing."""
    root = tempfile.mkdtemp()
    env = dict(os.environ, GIT_AUTHOR_NAME='t', GIT_AUTHOR_EMAIL='t@t',
               GIT_COMMITTER_NAME='t', GIT_COMMITTER_EMAIL='t@t')

    def run(cwd, date, *args):
        e = dict(env, GIT_AUTHOR_DATE=date, GIT_COMMITTER_DATE=date)
        subprocess.run(['git', '-C', cwd] + list(args), env=e, check=True,
                       capture_output=True)

    sub = os.path.join(root, 'foo')
    os.makedirs(os.path.join(sub, 'include'))
    body = [f'line {i}' for i in range(1, 21)]
    run(sub, '2026-01-01T00:00:00', 'init', '-q', '-b', 'develop')
    for date, text in (('2026-01-01T00:00:00', body),
                       ('2026-01-03T00:00:00', ['new'] * 5 + body)):
        with open(os.path.join(sub, 'include', 'F.h'), 'w') as f:
            f.write('\n'.join(text) + '\n')
        run(sub, date, 'add', '.')
        run(sub, date, 'commit', '-q', '-m', 'F.h')
    run(sub, '2026-01-03T00:00:00', 'update-ref',
        'refs/remotes/origin/develop', 'develop')
    md = os.path.join('manual', 'chapters', 'x.md')
    os.makedirs(os.path.join(root, 'manual', 'chapters'))
    with open(os.path.join(root, '.gitmodules'), 'w') as f:
        f.write('[submodule "foo"]\n\tpath = foo\n'
                '\turl = ../foo.git\n')
    with open(os.path.join(root, md), 'w') as f:
        f.write('`line` is in ([`F.h:3-4`](https://gitlab.com/smspp/foo/'
                '-/blob/develop/include/F.h#L3-4)).\n')
    run(root, '2026-01-02T00:00:00', 'init', '-q', '-b', 'develop')
    run(root, '2026-01-02T00:00:00', 'add', '.gitmodules', md)
    run(root, '2026-01-02T00:00:00', 'commit', '-q', '-m', 'x')
    here = os.getcwd()
    os.chdir(root)
    try:
        texts = []
        for _ in range(2):
            CACHE.clear()
            main(['--apply', md])
            texts.append(open(md, encoding='utf-8').read())
    finally:
        os.chdir(here)
        subprocess.run(['rm', '-rf', root])
    ok = '#L8-9' in texts[0] and 'F.h:8-9' in texts[0] \
        and texts[1] == texts[0]
    print('self-test', 'OK' if ok else 'KO')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
