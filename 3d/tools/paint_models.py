"""AI로 만든 모델 두 개(사자상·제사장의 집)의 색을 부위별로 또렷하게 다시 칠하고, 사자상의 깨진 꼬리 끝과 뭉개진 받침을 정리 (12/26)

  python3 tools/paint_models.py lion  <원본.glb> <결과.glb>
  python3 tools/paint_models.py house <원본.glb> <결과.glb>

- 색 경계가 번지지 않게, 경계에 걸친 꼭짓점만 부위마다 따로 만듦 (꼭짓점 수는 조금만 늘어남)
- 각진 면으로 보이게 하는 건 게임 쪽 재질(workshop.gd의 _facet)이 함
- 원본은 git에: lion은 0fd216f, house는 f457a9f
"""
import json, struct, sys
import numpy as np


def srgb(r, g, b):      # 화면에서 보는 색(0~1). 이 렌더러(gl_compatibility)는 꼭짓점 색을 그대로 화면 색으로 읽음
    return np.array([r, g, b], float)


def load(path):
    d = open(path, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    off = 28 + n

    def acc(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(d, t, a["count"] * k, off + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)
    p = j["meshes"][0]["primitives"][0]
    return acc(p["attributes"]["POSITION"]).astype(float), acc(p["indices"]).reshape(-1, 3).astype(int)


def weld(pos, tri):     # 같은 자리 꼭짓점을 하나로
    key = np.round(pos * 20000).astype(int)
    u, inv = np.unique(key, axis=0, return_inverse=True)
    out = np.zeros((len(u), 3))
    out[inv.ravel()] = pos
    t = inv.ravel()[tri]
    ok = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])
    return out, t[ok]


def cut_below(pos, tri, y):     # y보다 아래를 반듯하게 잘라 냄
    pos = list(map(tuple, pos))
    edge, out = {}, []

    def mid(a, b):
        k = (min(a, b), max(a, b))
        if k not in edge:
            p, q = np.array(pos[a]), np.array(pos[b])
            pos.append(tuple(p + (q - p) * (y - p[1]) / (q[1] - p[1])))
            edge[k] = len(pos) - 1
        return edge[k]
    for t in tri:
        poly = []
        for i in range(3):
            a, b = int(t[i]), int(t[(i + 1) % 3])
            ina, inb = pos[a][1] >= y, pos[b][1] >= y
            if ina:
                poly.append(a)
            if ina != inb:
                poly.append(mid(a, b))
        for i in range(1, len(poly) - 1):
            out.append((poly[0], poly[i], poly[i + 1]))
    return np.array(pos), np.array(out, int)


def ball(center, r, seg=8, rings=5, tip=0.0, axis=None):     # 각진 공. tip > 0이면 위로 갈수록 뾰족하게
    pts, tri = [], []
    for i in range(rings + 1):
        a = np.pi * i / rings
        for k in range(seg):
            b = 2 * np.pi * (k + 0.5 * (i % 2)) / seg
            y = np.cos(a)
            w = np.sin(a) * (1.0 - tip * max(0.0, y))
            pts.append([w * np.cos(b), y * (1.0 + tip * 0.6 * (y > 0)), w * np.sin(b)])
    for i in range(rings):
        for k in range(seg):
            a, b = i * seg + k, i * seg + (k + 1) % seg
            c, d = a + seg, b + seg
            tri += [(a, b, c), (b, d, c)] if i % 2 == 0 else [(a, b, d), (a, d, c)]
    p = np.array(pts) * np.array(r)
    if axis is not None:
        p = p @ np.array(axis).T
    return p + np.array(center), np.array(tri)


def fix_winding(pos, tri, center):     # 바깥을 보게 뒤집기 (볼록한 조각용)
    n = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]])
    out = np.einsum("ij,ij->i", n, pos[tri].mean(1) - np.array(center)) < 0
    tri = tri.copy()
    tri[out] = tri[out][:, ::-1]
    return tri


def save(path, pos, tri, col):     # col: 삼각형마다 색
    lo = tri.min()
    nrm = np.zeros_like(pos)
    fn = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]])
    for k in range(3):
        np.add.at(nrm, tri[:, k], fn)
    nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-12
    ids, P, N, C, idx = {}, [], [], [], []
    for t, c in zip(tri, col):
        for v in t:
            k = (int(v),) + tuple(np.round(c, 4))
            if k not in ids:
                ids[k] = len(P)
                P.append(pos[v]); N.append(nrm[v]); C.append(list(c) + [1.0])
            idx.append(ids[k])
    P, N, C, idx = np.array(P, "<f4"), np.array(N, "<f4"), np.array(C, "<f4"), np.array(idx, "<u4")
    blobs = [P.tobytes(), N.tobytes(), idx.tobytes(), C.tobytes()]
    views, off = [], 0
    for b in blobs:
        views.append({"buffer": 0, "byteOffset": off, "byteLength": len(b)})
        off += len(b)
    j = {"asset": {"version": "2.0", "generator": "paint_models.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0}],
         "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 3}, "indices": 2, "material": 0}]}],
         "materials": [{"pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.9}}],
         "buffers": [{"byteLength": off}], "bufferViews": views,
         "accessors": [{"bufferView": 0, "componentType": 5126, "count": len(P), "type": "VEC3", "min": P.min(0).tolist(), "max": P.max(0).tolist()},
                       {"bufferView": 1, "componentType": 5126, "count": len(N), "type": "VEC3"},
                       {"bufferView": 2, "componentType": 5125, "count": len(idx), "type": "SCALAR"},
                       {"bufferView": 3, "componentType": 5126, "count": len(C), "type": "VEC4"}]}
    js = json.dumps(j).encode()
    js += b" " * (-len(js) % 4)
    body = b"".join(blobs)
    open(path, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(body)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(body), b"BIN\0") + body)
    print(path, "꼭짓점", len(P), "면", len(tri))


# ── 사자상: 몸(금) · 갈기(짙은 청동) · 얼굴(밝은 금) · 눈코 · 귀 · 꼬리 끝 털 ──
GOLD, MANE, FACE, DARK = srgb(0.93, 0.68, 0.24), srgb(0.66, 0.36, 0.13), srgb(1.0, 0.82, 0.42), srgb(0.20, 0.10, 0.06)
FOOT = 0.497      # 발바닥 높이 (이 아래는 뭉개진 받침이라 잘라 내고, 받침은 게임에서 반듯하게 만듦)


def lion(src, dst):
    pos, tri = weld(*load(src))
    pos, tri = cut_below(pos, tri, FOOT)
    c = pos[tri].mean(1)
    top = pos[tri][:, :, 1].max(1)
    paddle = (c[:, 0] > 0.185) & ((top > 0.672) | (c[:, 1] > 0.655))      # 깨진 꼬리 끝
    tri = tri[~paddle]
    # 이마 위 외뿔처럼 솟은 혹은 눌러 둠
    knob = (pos[:, 1] > 0.955) & (pos[:, 0] < -0.15) & (np.abs(pos[:, 2] - 0.005) < 0.04)
    pos[knob, 1] = 0.955 + (pos[knob, 1] - 0.955) * 0.15
    c = pos[tri].mean(1)
    x, y, z = c.T
    col = np.tile(GOLD, (len(tri), 1))
    mane = (y > 0.772) | ((x < -0.115) & (y > 0.655 + 0.25 * np.abs(z)))
    face = (x < -0.155) & (y > 0.80) & (y < 0.955) & (np.abs(z - 0.015) < 0.062)
    col[mane & (x < 0.12)] = MANE
    col[face] = FACE
    parts = [(pos, tri, col)]

    def hit(yy, zz):      # 앞(-x)에서 본 겉면 자리
        a, b, d = pos[tri[:, 0]], pos[tri[:, 1]], pos[tri[:, 2]]
        den = (b[:, 1] - d[:, 1]) * (a[:, 2] - d[:, 2]) + (d[:, 2] - b[:, 2]) * (a[:, 1] - d[:, 1]) + 1e-12
        u = ((b[:, 1] - d[:, 1]) * (zz - d[:, 2]) + (d[:, 2] - b[:, 2]) * (yy - d[:, 1])) / den
        v = ((d[:, 1] - a[:, 1]) * (zz - d[:, 2]) + (a[:, 2] - d[:, 2]) * (yy - d[:, 1])) / den
        ok = (u >= 0) & (v >= 0) & (u + v <= 1)
        return (u * a[:, 0] + v * b[:, 0] + (1 - u - v) * d[:, 0])[ok].min()

    def add(center, r, color, **k):
        p, t = ball(center, r, **k)
        parts.append((p, fix_winding(p, t, center), np.tile(color, (len(t), 1))))
    for s in (-1, 1):
        ze = 0.013 + s * 0.036
        add((hit(0.893, ze) + 0.004, 0.893, ze), (0.010, 0.011, 0.012), DARK, seg=6, rings=4)
        add((-0.125, 0.962, 0.005 + s * 0.070), (0.020, 0.036, 0.028), MANE, seg=6, rings=4)
    add((hit(0.845, 0.012) + 0.004, 0.845, 0.012), (0.012, 0.010, 0.017), DARK, seg=6, rings=4)
    end = pos[np.unique(tri)]
    end = end[(end[:, 0] > 0.24) & (end[:, 1] > 0.62)].mean(0)
    print("꼬리 끝", end.round(3))
    add((end[0], end[1] + 0.045, end[2]), (0.044, 0.075, 0.044), MANE, tip=0.55, seg=7, rings=5)
    P, T, C, n = [], [], [], 0
    for p, t, cc in parts:
        P.append(p); T.append(t + n); C.append(cc); n += len(p)
    save(dst, np.vstack(P), np.vstack(T), np.vstack(C))


# ── 제사장의 집: 받침 · 벽 · 기둥 · 문 · 창 · 금 테 · 청금석 지붕 · 앞 박공 ──
def house(src, dst):
    pos, tri = weld(*load(src))
    c = pos[tri].mean(1)
    n = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]])
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    x, y, z = c.T
    col = np.tile(srgb(0.80, 0.64, 0.43), (len(tri), 1))                       # 벽
    pillar = ((x < -0.156) | (x > 0.174)) & (((z > 0.104) & (z < 0.21)) | (z < -0.246)) & (y > 0.095) & (y < 0.6)
    col[pillar] = srgb(0.90, 0.80, 0.62)
    col[pillar & (y > 0.468)] = srgb(0.93, 0.66, 0.22)                          # 기둥머리
    col[y < 0.096] = srgb(0.74, 0.62, 0.46)                                     # 받침
    arch = (np.abs(x - 0.007) < 0.108) & ((y < 0.42) | (np.hypot(x - 0.007, y - 0.42) < 0.108)) & (y > 0.097)
    door = arch & (z > 0.02) & (z < 0.2)
    col[door] = srgb(0.42, 0.24, 0.13)
    for kx in (-0.064, 0.084):
        col[door & (np.hypot(x - kx, y - 0.279) < 0.021)] = srgb(0.96, 0.74, 0.28)      # 손잡이
    win = (np.abs(z + 0.084) < 0.079) & (y > 0.293) & ((y < 0.39) | (np.hypot(z + 0.084, y - 0.39) < 0.083)) & (np.abs(x) > 0.08) & (np.abs(x) < 0.24)
    col[win] = srgb(0.24, 0.20, 0.24)
    roof = y > 0.612
    col[roof] = srgb(0.30, 0.50, 0.88)
    col[(y > 0.592) & (y <= 0.614)] = srgb(0.93, 0.66, 0.22)                    # 처마 금 테
    gable = (z > 0.12) & (n[:, 2] > 0.5) & (y > 0.608) & (np.abs(x - 0.008) < (0.765 - y) * 1.02)
    col[gable] = srgb(0.96, 0.86, 0.64)
    col[gable & (np.hypot(x - 0.002, y - 0.632) < 0.064)] = srgb(0.93, 0.66, 0.22)      # 박공의 반원 장식
    col[y > 0.885] = srgb(0.93, 0.66, 0.22)
    save(dst, pos, tri, col)


if __name__ == "__main__":
    {"lion": lion, "house": house}[sys.argv[1]](sys.argv[2], sys.argv[3])
