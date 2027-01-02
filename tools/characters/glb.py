"""Small GLB writer: meshes, skin, morph targets and animation clips."""
import json, struct
import numpy as np


class Glb:
    def __init__(self):
        self.bin = bytearray()
        self.j = dict(asset=dict(version="2.0", generator="PARTNERS character builder"), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[],
                      materials=[], accessors=[], bufferViews=[], textures=[], images=[], samplers=[dict(magFilter=9729, minFilter=9987)], animations=[], skins=[])

    def view(self, data, target=None):
        while len(self.bin) % 4:
            self.bin.append(0)
        v = dict(buffer=0, byteOffset=len(self.bin), byteLength=len(data))
        if target:
            v["target"] = target
        self.bin += data
        self.j["bufferViews"].append(v)
        return len(self.j["bufferViews"]) - 1

    def acc(self, a, kind, target=None, bounds=False):
        a = np.ascontiguousarray(a)
        ct = {"f4": 5126, "u2": 5123, "u4": 5125, "u1": 5121}[a.dtype.str[1:]]
        d = dict(bufferView=self.view(a.tobytes(), target), componentType=ct, count=len(a), type=kind)
        if bounds:
            b = a.reshape(len(a), -1)
            d["min"], d["max"] = b.min(0).tolist(), b.max(0).tolist()
        self.j["accessors"].append(d)
        return len(self.j["accessors"]) - 1

    def image(self, path):
        data = open(path, "rb").read()
        mime = "image/png" if data[:4] == b"\x89PNG" else "image/jpeg"
        self.j["images"].append(dict(bufferView=self.view(data), mimeType=mime, name=path.split("/")[-1].rsplit(".", 1)[0]))
        self.j["textures"].append(dict(source=len(self.j["images"]) - 1, sampler=0))
        return len(self.j["textures"]) - 1

    def material(self, name, tex=None, normal=None, rough=.8, metal=0., mask=False, double=False, color=(1, 1, 1, 1), cutoff=.5):
        m = dict(name=name, pbrMetallicRoughness=dict(baseColorFactor=list(color), roughnessFactor=rough, metallicFactor=metal), doubleSided=double)
        if tex:
            m["pbrMetallicRoughness"]["baseColorTexture"] = dict(index=self.image(tex))
        if normal:
            m["normalTexture"] = dict(index=self.image(normal))
        if mask:
            m["alphaMode"], m["alphaCutoff"] = "MASK", cutoff
        self.j["materials"].append(m)
        return len(self.j["materials"]) - 1

    def prim(self, pos, nrm, uv, tris, mat, weights=None, morphs=None):
        at = dict(POSITION=self.acc(pos.astype("<f4"), "VEC3", 34962, True), NORMAL=self.acc(nrm.astype("<f4"), "VEC3", 34962), TEXCOORD_0=self.acc(uv.astype("<f4"), "VEC2", 34962))
        if weights is not None:
            idx = np.argsort(-weights, 1)[:, :4]
            w = np.take_along_axis(weights, idx, 1)
            w = w / w.sum(1, keepdims=True)
            idx = np.where(w > 0, idx, 0)
            at["JOINTS_0"] = self.acc(idx.astype("u1"), "VEC4", 34962)
            at["WEIGHTS_0"] = self.acc(w.astype("<f4"), "VEC4", 34962)
        p = dict(attributes=at, indices=self.acc(tris.reshape(-1).astype("<u4"), "SCALAR", 34963), material=mat)
        if morphs is not None:
            p["targets"] = [dict(POSITION=self.acc(d.astype("<f4"), "VEC3", 34962, True), NORMAL=self.acc(n.astype("<f4"), "VEC3", 34962)) for d, n in morphs]
        return p

    def node(self, **k):
        self.j["nodes"].append(k)
        return len(self.j["nodes"]) - 1

    def save(self, path):
        for k in [k for k, v in self.j.items() if v == []]:
            del self.j[k]
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j["buffers"] = [dict(byteLength=len(self.bin))]
        js = json.dumps(self.j, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(js) + 8 + len(self.bin)))
            f.write(struct.pack("<I4s", len(js), b"JSON") + js)
            f.write(struct.pack("<I4s", len(self.bin), b"BIN\0") + self.bin)
