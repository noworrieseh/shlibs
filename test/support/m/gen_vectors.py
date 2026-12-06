#!/usr/bin/env python3
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Regenerates the lib/m test vectors in this directory from independent Python models:
# decimal.Decimal and fractions.Fraction for m.* and m.int.*, Python integers for m.fix.*, and an
# exact-rational IEEE 754 rounding model (below) for m.float.*.  Run it from anywhere:
#   python3 test/support/m/gen_vectors.py
# Each line is  OP A B C WANT  ('-' for an unused argument); WANT is FAIL1 or FAIL2 for status 1 or 2.
# Nothing in lib/ uses Python: these files are only read by test/unit/m.
import os, random, math, decimal as D
from decimal import Decimal as Dc
from fractions import Fraction as F
OUT = os.path.dirname(os.path.abspath(__file__))
BIG = D.Context(prec=9999, Emax=10**9, Emin=-10**9)
D.getcontext().prec = 1200


def canon(x):
    """m's canonical text: plain while it needs at most 20 padding zeros, else d.ddde+-X"""
    if x == 0:
        return '0'
    s, dig, e = x.as_tuple()
    full = ''.join(map(str, dig))
    ds = full.rstrip('0') or '0'
    e += len(full) - len(ds)
    sign = '-' if s else ''
    n = len(ds)
    if 0 <= e <= 20:
        return sign + ds + '0' * e
    if e < 0 and n > -e:
        return sign + ds[:n + e] + '.' + ds[n + e:]
    if e < 0 and -e - n <= 20:
        return sign + '0.' + '0' * (-e - n) + ds
    return f"{sign}{ds[0]}{'.' + ds[1:] if n > 1 else ''}e{n - 1 + e}"


def line(L, op, *args):
    *a, want = args
    a = list(a) + ['-'] * (3 - len(a))
    L.append(' '.join([op] + [str(x) for x in a] + [str(want)]))


# ---------------------------------------------------------------- decimals (m.*)
def gen_dec():
    random.seed(11)
    L = []
    ctx = D.Context(prec=16, rounding=D.ROUND_HALF_EVEN, Emax=10**9, Emin=-10**9)

    def rnd():
        k = random.choice([1, 1, 2, 3, 5, 9, 12, 17, 18, 19, 25, 40])
        d = str(random.randrange(10 ** k))
        e = random.choice([0, 0, 0, -1, -2, -3, -5, 1, 2, -10, -20, 5, 30, -30])
        s = random.choice(['', '', '-'])
        return f"{s}{d}e{e}" if random.random() < .3 else str(Dc(s + d).scaleb(e))

    def fixed(q, p):
        qs = f"{q:f}" if p > 0 else f"{q.quantize(Dc(1), context=BIG):f}"
        return qs[1:] if qs.startswith('-') and Dc(qs) == 0 else qs

    for i in range(40):
        a = rnd()
        b = rnd()
        A = Dc(a)
        B = Dc(b)
        line(L, 'add', a, b, canon(BIG.add(A, B)))
        line(L, 'sub', a, b, canon(BIG.subtract(A, B)))
        line(L, 'mul', a, b, canon(BIG.multiply(A, B)))
        line(L, 'cmp', a, b, (A > B) - (A < B))
        if B != 0:
            line(L, 'div', a, b, canon(ctx.divide(A, B)))
            fa, fb = F(A), F(B)
            md = fa - fb * math.floor(fa / fb)
            rm = fa - fb * math.trunc(fa / fb)
            line(L, 'mod', a, b, canon(BIG.divide(Dc(md.numerator), Dc(md.denominator))))
            line(L, 'rem', a, b, canon(BIG.divide(Dc(rm.numerator), Dc(rm.denominator))))
        else:
            for op in ('div', 'mod', 'rem'):
                line(L, op, a, b, 'FAIL1')
        line(L, 'sqrt', abs(A), canon(ctx.sqrt(abs(A))))
        p = random.randrange(-3, 6)
        line(L, 'round', a, p, fixed(A.quantize(Dc(1).scaleb(-p), rounding=D.ROUND_HALF_UP, context=BIG), p))
        for mode, rd in [('half_even', D.ROUND_HALF_EVEN), ('half_up', D.ROUND_HALF_UP), ('half_down', D.ROUND_HALF_DOWN),
                         ('up', D.ROUND_UP), ('down', D.ROUND_DOWN), ('floor', D.ROUND_FLOOR), ('ceil', D.ROUND_CEILING)]:
            if random.random() < .4:
                line(L, 'quantize', a, p, mode, fixed(A.quantize(Dc(1).scaleb(-p), rounding=rd, context=BIG), p))
        n = random.randrange(1, 8)
        line(L, 'roundsig', a, n, canon(D.Context(prec=n, rounding=D.ROUND_HALF_EVEN, Emax=10**9, Emin=-10**9).plus(A)))
        line(L, 'floor', a, canon(A.to_integral_value(rounding=D.ROUND_FLOOR)))
        line(L, 'ceil', a, canon(A.to_integral_value(rounding=D.ROUND_CEILING)))
        line(L, 'trunc', a, canon(A.to_integral_value(rounding=D.ROUND_DOWN)))
        line(L, 'normalize', a, canon(A))
        line(L, 'abs', a, canon(abs(A)))
        line(L, 'neg', a, canon(-A))
        line(L, 'sign', a, (A > 0) - (A < 0))
        k = random.randrange(-4, 9)
        if not (A == 0 and k < 0):
            v = Dc(1) if k == 0 else BIG.power(A, k) if k > 0 else ctx.divide(Dc(1), BIG.power(A, -k))
            line(L, 'pow', a, k, canon(v))
    # edge cases worth keeping (the data.float.round and lib/math bugs among them)
    for a, b, w in [('0.1', '0.2', '0.3'), ('1e100', '-1e100', '0'), ('-0', '0', '0'), ('9.99', '0.01', '10'),
                    ('1e20', '1', '100000000000000000001'), ('1e21', '0', '1e21'), ('1e100000', '1', 'FAIL1'),
                    ('x', '1', 'FAIL2'), ('1.2.3', '1', 'FAIL2'), ('.5', '5.', '5.5'), ('+1E+2', '-1e-2', '99.99')]:
        line(L, 'add', a, b, w)
    for a, p, w in [('0.005', 2, '0.01'), ('0.055', 2, '0.06'), ('1.0051', 2, '1.01'), ('2.5', 0, '3'), ('-2.5', 0, '-3'),
                    ('9.999', 2, '10.00'), ('1250', -2, '1300'), ('-0.001', 2, '0.00'), ('1.5', 3, '1.500'), ('1', 'x', 'FAIL2')]:
        line(L, 'round', a, p, w)
    for a, b, w in [('9', '7', '1.285714285714286'), ('1', '3', '0.3333333333333333'), ('2', '3', '0.6666666666666667'),
                    ('1', '8', '0.125'), ('-1', '3', '-0.3333333333333333'), ('1', '0', 'FAIL1'), ('0', '5', '0')]:
        line(L, 'div', a, b, w)
    for a, w in [('2', '1.414213562373095'), ('2.25', '1.5'), ('-1', 'FAIL1'), ('0', '0'), ('1e-100', '1e-50')]:
        line(L, 'sqrt', a, w)
    line(L, 'pow', '1.0001', 10, canon(BIG.power(Dc('1.0001'), 10)))
    line(L, 'pow', 0, -1, 'FAIL1')
    # canonical plain inputs take the text fast path of abs, neg, sign, normalize, floor, ceil, trunc
    random.seed(17)
    for i in range(25):
        n = random.randrange(1, 18)
        f = random.randrange(0, min(n, 8) + 1)
        d = str(random.randrange(10 ** (n - 1), 10 ** n)) if n > 1 else str(random.randrange(10))
        x = Dc(d).scaleb(-f)
        x = -x if random.random() < .5 else x
        t = canon(x)
        for op, v in [('abs', abs(x)), ('neg', -x), ('normalize', x), ('floor', x.to_integral_value(rounding=D.ROUND_FLOOR)),
                      ('ceil', x.to_integral_value(rounding=D.ROUND_CEILING)), ('trunc', x.to_integral_value(rounding=D.ROUND_DOWN))]:
            line(L, op, t, canon(v))
        line(L, 'sign', t, (x > 0) - (x < 0))
    for t, w in [('1' + '0' * 18, '1000000000000000000'), ('-' + '9' * 18 + '.5', '-999999999999999999.5'), ('1' + '0' * 24, '1e24')]:
        line(L, 'normalize', t, w)
    line(L, 'floor', '-' + '9' * 18 + '.5', canon(Dc('-' + '9' * 18 + '.5').to_integral_value(rounding=D.ROUND_FLOOR)))
    line(L, 'ceil', '9' * 18 + '.5', canon(Dc('9' * 18 + '.5').to_integral_value(rounding=D.ROUND_CEILING)))
    line(L, 'pow', 2, '0.5', 'FAIL2')
    return L


# ---------------------------------------------------------------- integers (m.int.*)
def gen_int():
    random.seed(13)
    L = []
    for i in range(50):
        a = random.randrange(-10 ** random.randrange(1, 40), 10 ** random.randrange(1, 40))
        c = random.randrange(-10 ** random.randrange(1, 30), 10 ** random.randrange(1, 30)) or 7
        q = abs(a) // abs(c) * (1 if (a < 0) == (c < 0) else -1)
        line(L, 'div', a, c, q)
        line(L, 'fdiv', a, c, a // c)
        line(L, 'rem', a, c, a - q * c)
        line(L, 'mod', a, c, a % c)
        line(L, 'gcd', a, c, math.gcd(a, c))
        line(L, 'lcm', a, c, abs(a * c) // math.gcd(a, c) if a and c else 0)
        line(L, 'isqrt', abs(a), math.isqrt(abs(a)))
        line(L, 'tohex', a, ('-' if a < 0 else '') + format(abs(a), 'x'))
        line(L, 'fromhex', ('-' if a < 0 else '') + '0x' + format(abs(a), 'X'), a)
        m = abs(c) or 1
        e = random.randrange(0, 10 ** random.randrange(1, 25))
        line(L, 'powmod', a, e, m, pow(a, e, m))
    # short plain integers take the shell-arithmetic fast path
    for i in range(30):
        k = random.choice([1, 2, 9, 17, 18])
        a = random.randrange(-10 ** k, 10 ** k)
        c = random.randrange(-10 ** random.choice([1, 9, 18]), 10 ** 9) or 3
        q = abs(a) // abs(c) * (1 if (a < 0) == (c < 0) else -1)
        line(L, 'div', a, c, q)
        line(L, 'fdiv', a, c, a // c)
        line(L, 'rem', a, c, a - q * c)
        line(L, 'mod', a, c, a % c)
        line(L, 'gcd', a, c, math.gcd(a, c))
        line(L, 'isqrt', abs(a), math.isqrt(abs(a)))
    for op in ('div', 'fdiv', 'rem', 'mod'):
        line(L, op, 5, 0, 'FAIL1')
    line(L, 'div', '1.5', 1, 'FAIL2')
    line(L, 'div', '1e3', 7, 142)
    line(L, 'isqrt', -4, 'FAIL1')
    line(L, 'gcd', 0, 0, 0)
    line(L, 'powmod', 4, 13, 497, 445)
    line(L, 'powmod', 2, 10, 1, 0)
    line(L, 'powmod', 2, -1, 5, 'FAIL1')
    line(L, 'fromhex', 'xyz', 'FAIL2')
    return L


# ---------------------------------------------------------------- fixed-width (m.fix.*)
def gen_fix():
    random.seed(5)
    L = []
    T = {'i8': (8, 1), 'i16': (16, 1), 'i32': (32, 1), 'i64': (64, 1), 'u8': (8, 0), 'u16': (16, 0), 'u32': (32, 0), 'u64': (64, 0)}

    def lim(b, s):
        return (-(1 << (b - 1)), (1 << (b - 1)) - 1) if s else (0, (1 << b) - 1)

    def wrap(v, b, s):
        v &= (1 << b) - 1
        return v - (1 << b) if s and v >> (b - 1) else v

    def val(b, s):
        lo, hi = lim(b, s)
        r = random.random()
        if r < .2:
            return random.choice([lo, hi, 0, 1, -1 if s else 2, lo + 1, hi - 1])
        if r < .35:
            return random.randrange(lo, hi + 1)
        v = random.randrange(0, 1 << random.randrange(1, b))
        if s and random.random() < .5:
            v = -v
        return max(lo, min(hi, v))

    def word(p):
        w = wrap(p, 64, 1)
        return '(-9223372036854775807-1)' if w == -(1 << 63) else w

    for t, (b, s) in T.items():
        lo, hi = lim(b, s)
        for i in range(12):
            x = val(b, s)
            y = val(b, s)
            p = x & ((1 << b) - 1)
            for op, f in [('add', lambda a, c: a + c), ('sub', lambda a, c: a - c), ('mul', lambda a, c: a * c)]:
                r = f(x, y)
                line(L, op, t, x, y, r if lo <= r <= hi else 'FAIL1')
                line(L, op + '_wrap', t, x, y, wrap(r, b, s))
                line(L, op + '_sat', t, x, y, max(lo, min(hi, r)))
            if y:
                q = (abs(x) // abs(y)) * (1 if (x < 0) == (y < 0) else -1)
                line(L, 'div', t, x, y, q if lo <= q <= hi else 'FAIL1')
                line(L, 'rem', t, x, y, x - q * y)
            else:
                line(L, 'div', t, x, y, 'FAIL1')
                line(L, 'rem', t, x, y, 'FAIL1')
            for op, f in [('neg', lambda a: -a), ('abs', abs)]:
                r = f(x)
                line(L, op, t, x, r if lo <= r <= hi else 'FAIL1')
                line(L, op + '_wrap', t, x, wrap(r, b, s))
                line(L, op + '_sat', t, x, max(lo, min(hi, r)))
            q2 = y & ((1 << b) - 1)
            line(L, 'and', t, x, y, wrap(p & q2, b, s))
            line(L, 'or', t, x, y, wrap(p | q2, b, s))
            line(L, 'xor', t, x, y, wrap(p ^ q2, b, s))
            line(L, 'not', t, x, wrap(~p, b, s))
            n = random.randrange(0, b)
            line(L, 'shl', t, x, n, wrap(p << n, b, s))
            line(L, 'shr', t, x, n, x >> n)
            line(L, 'rotl', t, x, n, wrap(((p << n) | (p >> (b - n))) if n else p, b, s))
            line(L, 'rotr', t, x, n, wrap(((p >> n) | (p << (b - n))) if n else p, b, s))
            line(L, 'popcount', t, x, bin(p).count('1'))
            line(L, 'clz', t, x, b - p.bit_length())
            line(L, 'ctz', t, x, (p & -p).bit_length() - 1 if p else b)
            line(L, 'bswap', t, x, wrap(int.from_bytes(p.to_bytes(b // 8, 'big'), 'little'), b, s))
            line(L, 'tohex', t, x, format(p, '0%dx' % (b // 4)))
            line(L, 'toword', t, '0x' + format(p, 'x'), x if b < 64 else word(p))
            big = random.choice([random.randrange(-10 ** 25, 10 ** 25), x, hi + 1, lo - 1, 300, -1])
            line(L, 'cast', t, big, wrap(big, b, s))
            line(L, 'sat', t, big, max(lo, min(hi, big)))
            line(L, 'from', t, big, big if lo <= big <= hi else 'FAIL1')
            w = wrap(p, 64, 1)
            line(L, 'fromword', t, word(p), x if b == 64 else (x if lo <= w <= hi else 'FAIL2'))
            line(L, 'isvalid', t, x, 0)
        line(L, 'add', t, hi + 1, 0, 'FAIL2')
        line(L, 'shl', t, 1, b, 'FAIL2')
        line(L, 'min', t, lo)
        line(L, 'max', t, hi)
        line(L, 'isvalid', t, hi + 1, 1)
    # 19 and 20 digits at the edges of the 64-bit ranges (the half-compare path of the reader)
    for v in [2 ** 63 - 1, 2 ** 63, 2 ** 64 - 1, 2 ** 64, 10 ** 19 - 1, 10 ** 19, 18446744073709551614]:
        for t, lo, hi in [('i64', -2 ** 63, 2 ** 63 - 1), ('u64', 0, 2 ** 64 - 1)]:
            for x in (v, -v):
                w = x & (2 ** 64 - 1)
                w = w - 2 ** 64 if w >= 2 ** 63 else w
                ws = '(-9223372036854775807-1)' if w == -2 ** 63 else w
                line(L, 'toword', t, x, ws if lo <= x <= hi else 'FAIL2')
                if lo <= x <= hi:
                    line(L, 'fromword', t, ws, x)
        line(L, 'add', 'x' + t, 1, 1, 'FAIL2')
    return L


# ---------------------------------------------------------------- binary floats (m.float.*)
FM = {'f64': (53, -1022, 1023, 64), 'f32': (24, -126, 127, 32), 'f16': (11, -14, 15, 16), 'bf16': (8, -126, 127, 16)}


def rnd_fmt(x, f):
    """the IEEE value nearest the rational x (ties to even): (class, sign, M, E)"""
    P, emin, emax, W = FM[f]
    if x == 0:
        return ('z', 0, 0, 0)
    s = 1 if x < 0 else 0
    x = abs(x)
    t = x.numerator.bit_length() - x.denominator.bit_length()
    while F(2) ** t > x:
        t -= 1
    while F(2) ** (t + 1) <= x:
        t += 1
    lsb = max(t, emin) - (P - 1)
    q = x / F(2) ** lsb
    m = math.floor(q)
    r = q - m
    if r > F(1, 2) or (r == F(1, 2) and m % 2):
        m += 1
    if m == 2 ** P:
        m //= 2
        lsb += 1
    if m == 0:
        return ('z', s, 0, 0)
    if lsb + m.bit_length() - 1 > emax:
        return ('i', s, 0, 0)
    return ('n', s, m, lsb)


def pack(v, f):
    P, emin, emax, W = FM[f]
    c, s, m, e = v
    eb = W - P
    bias = (1 << (eb - 1)) - 1
    if c == 'q':
        return format((((1 << eb) - 1) << (P - 1)) | (1 << (P - 2)), '0%dx' % (W // 4))
    if c == 'z':
        b = 0
    elif c == 'i':
        b = ((1 << eb) - 1) << (P - 1)
    elif m < 1 << (P - 1):
        b = m
    else:
        b = ((e + P - 1 + bias) << (P - 1)) | (m - (1 << (P - 1)))
    return format((s << (W - 1)) | b, '0%dx' % (W // 4))


def unpack(h, f):
    P, emin, emax, W = FM[f]
    eb = W - P
    bias = (1 << (eb - 1)) - 1
    b = int(h, 16)
    s = b >> (W - 1)
    fe = (b >> (P - 1)) & ((1 << eb) - 1)
    fr = b & ((1 << (P - 1)) - 1)
    if fe == (1 << eb) - 1:
        return ('i', s, 0, 0) if fr == 0 else ('q', 0, 0, 0)
    if fe == 0:
        return ('z', s, 0, 0) if fr == 0 else ('n', s, fr, emin - (P - 1))
    return ('n', s, fr | (1 << (P - 1)), fe - bias - (P - 1))


def value(v):
    c, s, m, e = v
    return F(m) * F(2) ** e * (-1 if s else 1)


def exactdec(v):
    c, s, m, e = v
    if c == 'q':
        return 'nan'
    if c == 'i':
        return '-inf' if s else 'inf'
    if c == 'z':
        return '-0' if s else '0'
    d = Dc(m) * (Dc(2) ** e) if e >= 0 else Dc(m * 5 ** (-e)).scaleb(e)
    return canon(-d if s else d)


def short(v, f):
    """the shortest decimal that rounds back to v; the nearer of two, the even one on a tie"""
    c, s, m, e = v
    if c != 'n':
        return exactdec(v)
    P = FM[f][0]
    if e >= 0 and (m << e) < (1 << P):
        return ('-' if s else '') + str(m << e)
    x = abs(value(v))
    d = Dc(x.numerator) / Dc(x.denominator)
    for k in range(1, 18):
        unit = Dc(1).scaleb(d.adjusted() - k + 1)
        lo = d.quantize(unit, rounding='ROUND_FLOOR')
        hi = lo + unit
        ok = [c2 for c2 in (lo, hi) if rnd_fmt(F(c2), f) == ('n', 0, m, e)]
        if ok:
            if len(ok) == 2:
                dl, dh = d - lo, hi - d
                if dl != dh:
                    pick = lo if dl < dh else hi
                else:
                    pick = lo if int(lo.scaleb(-(d.adjusted() - k + 1))) % 2 == 0 else hi
            else:
                pick = ok[0]
            return ('-' if s else '') + canon(pick)


def hexf(v):
    c, s, m, e = v
    if c == 'q':
        return 'nan'
    if c == 'i':
        return '-inf' if s else 'inf'
    if c == 'z':
        return ('-' if s else '') + '0x0p+0'
    l = m.bit_length()
    x = e + l - 1
    fr = m - (1 << (l - 1))
    k = l - 1
    while k % 4:
        fr <<= 1
        k += 1
    h = '0x1' if fr == 0 or k == 0 else '0x1.' + format(fr, '0%dx' % (k // 4)).rstrip('0')
    return ('-' if s else '') + h + ('p+%d' % x if x >= 0 else 'p%d' % x)


def sqrt_fmt(v, f):
    c, s, m, e = v
    if c in 'zq':
        return v
    if s:
        return ('q', 0, 0, 0)
    if c == 'i':
        return v
    P = FM[f][0]
    A = value(v)
    num, den = A.numerator, A.denominator
    k = max(0, 2 * (P + 70) - (num.bit_length() - den.bit_length()))
    k += k % 2
    t = math.isqrt((num << k) // den)
    r = F(t, 2 ** (k // 2))
    if t * t * den != (num << k):
        r += F(1, 2 ** (k // 2 + 1))
    return rnd_fmt(r, f)


def arith(op, u, w, f):
    """IEEE 754 results, the special cases included"""
    if op == 'sub':
        w = (w[0], 1 - w[1] if w[0] != 'q' else 0, w[2], w[3])
        op = 'add'
    if u[0] == 'q' or w[0] == 'q':
        return ('q', 0, 0, 0)
    cu, cw, su, sw = u[0], w[0], u[1], w[1]
    if op == 'add':
        if cu == 'i':
            return ('q', 0, 0, 0) if cw == 'i' and su != sw else u
        if cw == 'i':
            return w
        if cu == 'z' and cw == 'z':
            return ('z', su & sw, 0, 0)
        r = value(u) + value(w)
        return ('z', 0, 0, 0) if r == 0 else rnd_fmt(r, f)
    s = su ^ sw
    if op == 'mul':
        if {cu, cw} == {'i', 'z'}:
            return ('q', 0, 0, 0)
        if 'i' in (cu, cw):
            return ('i', s, 0, 0)
        if 'z' in (cu, cw):
            return ('z', s, 0, 0)
        r = rnd_fmt(value(u) * value(w), f)
    else:
        if cu == cw and cu in 'iz':
            return ('q', 0, 0, 0)
        if cu == 'i' or cw == 'z':
            return ('i', s, 0, 0)
        if cu == 'z' or cw == 'i':
            return ('z', s, 0, 0)
        r = rnd_fmt(value(u) / value(w), f)
    return ('z', s, 0, 0) if r[0] == 'z' else r


def gen_float():
    random.seed(9)
    L = []

    def randbits(f):
        P, emin, emax, W = FM[f]
        r = random.random()
        if r < .06:
            return random.choice(['0' * (W // 4), '8' + '0' * (W // 4 - 1)])
        if r < .09:
            return pack(random.choice([('i', 0, 0, 0), ('i', 1, 0, 0), ('q', 0, 0, 0)]), f)
        if r < .2:
            return format((random.getrandbits(1) << (W - 1)) | random.randrange(1, 1 << (P - 1)), '0%dx' % (W // 4))
        if r < .25:
            return pack(('n', random.getrandbits(1), (1 << P) - 1, emax - (P - 1)), f)
        eb = W - P
        fe = random.randrange(1, (1 << eb) - 1)
        return format((random.getrandbits(1) << (W - 1)) | (fe << (P - 1)) | random.getrandbits(P - 1), '0%dx' % (W // 4))

    def randdec():
        k = random.randrange(1, 22)
        d = str(random.randrange(10 ** (k - 1) if k > 1 else 0, 10 ** k))
        e = random.choice([0, -1, -2, -5, -10, -20, -30, -45, -300, -310, -320, 1, 5, 10, 30, 38, 39, 300, 308, 309,
                           -38, -39, -40, -44, -46, 4, -6, -8])
        return ('-' if random.random() < .3 else '') + d + 'e' + str(e)

    def tobits(x, f):
        X = Dc(x)
        return pack(('z', 1 if x.startswith('-') else 0, 0, 0), f) if X == 0 else pack(rnd_fmt(F(X), f), f)

    for f in ['f64', 'f32', 'f16', 'bf16']:
        for i in range(14):
            x = randdec()
            line(L, 'tobits', f, x, tobits(x, f))
            b = randbits(f)
            u = unpack(b, f)
            line(L, 'todec', f, '0x' + b, short(u, f))
            line(L, 'tohex', f, '0x' + b, hexf(u))
            if f != 'f64' or u[0] != 'n' or u[3] > -200:
                line(L, 'exact', f, '0x' + b, exactdec(u))
            line(L, 'tobits', f, hexf(u), pack(u, f))
            if u[0] == 'n':
                line(L, 'tobits', f, short(u, f), pack(u, f))
            cls = {'z': 'zero', 'i': 'inf', 'q': 'nan'}.get(u[0]) or ('subnormal' if u[2] < 1 << (FM[f][0] - 1) else 'normal')
            line(L, 'class', f, '0x' + b, cls)
            b2 = randbits(f)
            w = unpack(b2, f)
            for op in ('add', 'sub', 'mul', 'div'):
                line(L, op, f, '0x' + b, '0x' + b2, '0x' + pack(arith(op, u, w, f), f))
            line(L, 'sqrt', f, '0x' + b, '0x' + pack(sqrt_fmt(u, f), f))
            line(L, 'neg', f, '0x' + b, '0x' + (pack(u, f) if u[0] == 'q' else pack((u[0], 1 - u[1], u[2], u[3]), f)))
            line(L, 'abs', f, '0x' + b, '0x' + (pack(u, f) if u[0] == 'q' else pack((u[0], 0, u[2], u[3]), f)))
            if 'q' in (u[0], w[0]):
                line(L, 'cmp', f, '0x' + b, '0x' + b2, 'FAIL1')
            else:
                key = lambda v: (float('inf') if v[1] == 0 else float('-inf')) if v[0] == 'i' else value(v)
                A, B = key(u), key(w)
                line(L, 'cmp', f, '0x' + b, '0x' + b2, (A > B) - (A < B))
            x2, y2 = randdec(), randdec()
            vx, vy = rnd_fmt(F(Dc(x2)), f), rnd_fmt(F(Dc(y2)), f)
            if vx[0] == 'n' and vy[0] == 'n':
                line(L, 'add', f, x2, y2, short(arith('add', vx, vy, f), f))
                line(L, 'mul', f, x2, y2, short(arith('mul', vx, vy, f), f))
    for args in [('add', 'f64', '0.1', '0.2', '0.30000000000000004'), ('tobits', 'f64', '1e2000', '7ff0000000000000'),
                 ('tobits', 'f64', '-0e30', '8000000000000000'), ('tobits', 'f32', '1.5', '3fc00000'),
                 ('tobits', 'f64', '2.4703282292062327e-324', '0000000000000000'),
                 ('tobits', 'f64', '2.4703282292062328e-324', '0000000000000001'),
                 ('tobits', 'f64', '1.7976931348623158e308', '7fefffffffffffff'),
                 ('tobits', 'f64', '1.7976931348623159e308', '7ff0000000000000'),
                 ('tobits', 'f64', 'NaN', '7ff8000000000000'), ('tobits', 'f32', '-Infinity', 'ff800000'),
                 ('tobits', 'f64', '0x3ff8', 'FAIL2'), ('tobits', 'f64', 'x', 'FAIL2'), ('tobits', 'f128', '1', 'FAIL2'),
                 ('todec', 'f64', '0x3fb999999999999a', '0.1'), ('todec', 'f64', '0x0000000000000001', '5e-324'),
                 ('todec', 'f64', '0x7fefffffffffffff', '1.7976931348623157e308'), ('todec', 'f32', '0x7f7fffff', '3.4028235e38'),
                 ('todec', 'f32', '0.1', '0.1'), ('todec', 'f64', '9007199254740993', '9007199254740992'),
                 ('exact', 'f32', '0.1', '0.100000001490116119384765625'),
                 ('tohex', 'f64', '0.1', '0x1.999999999999ap-4'), ('tohex', 'f64', '0x0000000000000001', '0x1p-1074'),
                 ('div', 'f64', '1', '0', 'inf'), ('div', 'f64', '-1', '0', '-inf'), ('div', 'f64', '0', '0', 'nan'),
                 ('sqrt', 'f64', '-1', 'nan'), ('sqrt', 'f64', '-0', '-0'), ('sqrt', 'f64', '2', '1.4142135623730951'),
                 ('sub', 'f64', '1', '1', '0'), ('add', 'f64', '-0', '-0', '-0'), ('mul', 'f64', 'inf', '0', 'nan'),
                 ('neg', 'f64', '0', '-0'), ('abs', 'f64', '-inf', 'inf'), ('neg', 'f32', '0x3fc00000', '0xbfc00000'),
                 ('add', 'f32', '0x1.8p+0', '0x1p-1', '0x1p+1'), ('cmp', 'f64', '-0', '0', '0'), ('cmp', 'f64', 'nan', '1', 'FAIL1'),
                 ('tobits', 'f16', '65520', '7c00'),
                 ('class', 'f64', '5e-324', 'subnormal'), ('class', 'f32', '-0', 'zero')]:
        line(L, *args)
    for f, x in [('f16', '65504'), ('bf16', '3.14159'), ('f64', '9007199254740993'), ('f32', '16777217'), ('f16', '1e-7')]:
        line(L, 'todec', f, x, short(rnd_fmt(F(Dc(x)), f), f))
    return L


for name, gen in [('dec', gen_dec), ('int', gen_int), ('fix', gen_fix), ('float', gen_float)]:
    L = gen()
    with open(os.path.join(OUT, name + '.txt'), 'w') as fh:
        fh.write('# Copyright (c) 2026 Andrew Selkirk\n# SPDX-License-Identifier: MIT\n')
        fh.write('\n'.join(L) + '\n')
    print(name, len(L))
