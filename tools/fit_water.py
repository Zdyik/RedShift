"""Reproduce and verify the 13 by 13 radial gravity-wave operator.

Run with Python 3. No packages or Godot installation required.
"""
from math import cos, sin, pi, tanh
from pathlib import Path


OFFSETS = [(i, j) for j in range(1, 7) for i in range(j+1) if i*i+j*j <= 36]


def response(kx, ky):
    # Average the eight rotations/reflections of each tap before fitting.
    return [1-.5*(cos(i*kx)*cos(j*ky)+cos(j*kx)*cos(i*ky))
            for i, j in OFFSETS]


def fit():
    n = len(OFFSETS)
    normal = [[.08*int(i == j) for j in range(n)] for i in range(n)]
    rhs = [0.0]*n
    for m in range(1, 95):
        q = m*pi/94
        target = q*tanh(1.8*q)
        weight = ((.3 if q > 2.7 else 1.)/(.07+q))**2
        for a in range(17):
            row = response(q*cos(a*pi/64), q*sin(a*pi/64))
            for i, left in enumerate(row):
                rhs[i] += weight*left*target
                for j, right in enumerate(row):
                    normal[i][j] += weight*left*right
    # The positive diagonal regulariser makes the normal matrix positive definite.
    for p in range(n):
        scale = normal[p][p]
        normal[p] = [v/scale for v in normal[p]]
        rhs[p] /= scale
        for i in range(n):
            if i == p:
                continue
            factor = normal[i][p]
            normal[i] = [v-factor*u for v, u in zip(normal[i], normal[p])]
            rhs[i] -= factor*rhs[p]
    return rhs


def verify():
    shader = (Path(__file__).resolve().parents[1]/'game/scripts/water_field.gd').read_text('utf-8')
    weights = []
    for (i, j), raw in zip(OFFSETS, fit()):
        count = 4 if i in (0, j) else 8
        coefficient = round(raw/count, 7)
        tap = f'oct(j,{i},{j})'
        if i == j:
            tap = f'diag(j,{j})'
        elif not i:
            tap = 'lap' if j == 1 else f'axis(j,{j})'
        expected = f'{coefficient:+.7f}*{tap}'.replace('0.', '.')
        if j == 1 and i == 0:
            expected = expected[1:]
        assert expected in shader, expected
        weights.append(coefficient*count)

    def symbol(x, y):
        return sum(a*b for a, b in zip(weights, response(x, y)))

    peak = 0.
    for i in range(129):
        for j in range(i+1):
            value = symbol(pi*i/128, pi*j/128)
            assert value >= 0., (i, j, value)
            peak = max(peak, value)
    assert peak*9.81/(3600*.018) < 3.9
    worst = 0.
    for m in range(1, 101):
        q = m*.025
        ring = [symbol(q*cos(a*pi/128), q*sin(a*pi/128)) for a in range(33)]
        worst = max(worst, (max(ring)/min(ring))**.5-1)
    assert worst < .003, worst
    print(f'{len(weights)} groups match GLSL, peak {peak:.4f}, max angular frequency spread {worst:.3%}')


if __name__ == '__main__':
    verify()
