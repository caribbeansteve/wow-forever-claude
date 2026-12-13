#!/usr/bin/env python3
"""Convert a WoW SavedVariables file (ClaudeContext.lua) to JSON on stdout.

Handles the subset of Lua that WoW writes for SavedVariables: tables,
["string"] and [number] keys, strings, numbers, true/false/nil, and comments.
Usage: python3 parse_snapshot.py path/to/ClaudeContext.lua [--summary]
"""
import json, re, sys

TOKEN = re.compile(r'''\s*(?:
    (--[^\n]*)                     # comment
  | ("(?:\\.|[^"\\])*")            # string
  | (-?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?)  # number
  | ([A-Za-z_][A-Za-z0-9_]*)       # name
  | (.)                            # punctuation
)''', re.X | re.S)

def tokens(src):
    pos = 0
    while pos < len(src):
        m = TOKEN.match(src, pos)
        if not m or m.end() == pos:
            break
        pos = m.end()
        com, s, num, name, p = m.groups()
        if com: continue
        if s is not None: yield ('str', bytes(s[1:-1], 'utf-8').decode('unicode_escape') if '\\' in s else s[1:-1])
        elif num is not None: yield ('num', float(num) if any(c in num for c in '.eE') else int(num))
        elif name is not None: yield ('name', name)
        elif p and not p.isspace(): yield ('p', p)

class Parser:
    def __init__(self, src): self.t = list(tokens(src)); self.i = 0
    def peek(self): return self.t[self.i] if self.i < len(self.t) else (None, None)
    def next(self): tok = self.peek(); self.i += 1; return tok
    def expect(self, v):
        tok = self.next()
        if tok[1] != v: raise ValueError(f'expected {v!r}, got {tok!r}')
    def value(self):
        kind, v = self.next()
        if kind in ('str', 'num'): return v
        if kind == 'name': return {'true': True, 'false': False, 'nil': None}.get(v, v)
        if v == '{': return self.table()
        raise ValueError(f'unexpected {v!r}')
    def table(self):
        d, arr, n = {}, [], 1
        while self.peek()[1] != '}':
            kind, v = self.peek()
            if v == '[':
                self.next(); key = self.value(); self.expect(']'); self.expect('='); d[key] = self.value()
            elif kind == 'name' and self.t[self.i + 1][1] == '=':
                self.next(); self.next(); d[v] = self.value()
            else:
                arr.append(self.value())
            if self.peek()[1] in (',', ';'): self.next()
        self.next()
        if arr and not d: return arr
        if not arr and d and all(isinstance(k, int) for k in d):
            return [d[k] for k in sorted(d)]
        for k, v in enumerate(arr, 1): d[k] = v
        return {str(k): v for k, v in d.items()}

def parse(src):
    p = Parser(src); out = {}
    while p.peek()[0]:
        kind, name = p.next()
        if kind == 'name' and p.peek()[1] == '=':
            p.next(); out[name] = p.value()
    return out

if __name__ == '__main__':
    data = parse(open(sys.argv[1], encoding='utf-8', errors='replace').read())
    db = data.get('ClaudeContextDB', data)
    if '--summary' in sys.argv and isinstance(db, dict):
        db = {**db, 'completedQuestIDs': f"{len(db.get('completedQuestIDs') or [])} ids"}
    json.dump(db, sys.stdout, indent=1, ensure_ascii=False)
    print()
