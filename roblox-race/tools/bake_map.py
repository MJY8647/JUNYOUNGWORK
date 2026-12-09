"""맵 굽기: CourseBuilder가 만드는 맵을 Rojo 모델 파일(map/Course.model.json)로 저장해요.
게임 파일(.rbxlx)에 이 맵이 들어가서 Studio 편집 화면에서 바로 보여요.

사용법 (roblox-race 폴더에서):
  python3 tools/bake_map.py [--short] [--luau 경로] [--check]
  rojo build default.project.json -o build/SnowRoofRace.rbxlx
"""
import json, os, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[1:]
short = "--short" in args
luau = args[args.index("--luau") + 1] if "--luau" in args else "luau"

def read(p):
    return open(os.path.join(ROOT, p), encoding="utf-8").read().replace("--!strict", "")

cfg = read("src/shared/Config.lua")
if short:
    cfg = cfg.replace("Config.ShortCourse = false", "Config.ShortCourse = true")
cb = read("src/server/CourseBuilder.lua").replace("require(ReplicatedStorage.Shared.Config)", "(function()\n" + cfg + "\nend)()")
cb = cb.replace("return CourseBuilder", "print(serialize(CourseBuilder.Create()))")
DEBUG = "--debug" in args
src = read("tests/support/RobloxMock.luau") + "\n" + cb
with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False, encoding="utf-8") as f:
    f.write(src)
out = subprocess.run([luau, f.name], capture_output=True, text=True)
os.unlink(f.name)
if out.returncode != 0:
    sys.exit(out.stderr)
tree = json.loads(out.stdout)

# 모형 값 → Rojo 속성 값
IGNORE = {"Position", "PixelsPerStud"}
def prop(cls, key, v):
    if isinstance(v, dict):
        if "v3" in v:
            return {"Vector3": v["v3"]}
        if "cf" in v:
            c = v["cf"]
            return {"CFrame": {"position": c[0:3], "orientation": [c[3:6], c[6:9], c[9:12]]}}
        if "c3" in v:
            return {"Color3": v["c3"]}
        if "udim2" in v:
            a = v["udim2"]
            return {"UDim2": [[a[0], int(a[1])], [a[2], int(a[3])]]}
        if "enum" in v:
            return v["enum"].split(".")[-1]
        if "huge" in v:
            return 1e30
        return None
    return v

def convert(node):
    cls = node["class"]
    props = {}
    for k, v in node["props"].items():
        if k in IGNORE:
            continue
        if cls == "Part" and k == "Shape":
            props[k] = v["enum"].split(".")[-1]
            continue
        val = prop(cls, k, v)
        if val is not None:
            props[k] = val
    if node["attrs"]:
        attrs = {}
        for k, v in node["attrs"].items():
            if isinstance(v, bool):
                attrs[k] = {"Bool": v}
            elif isinstance(v, (int, float)):
                attrs[k] = {"Float64": v}
            elif isinstance(v, str):
                attrs[k] = {"String": v}
        props["Attributes"] = {"Attributes": attrs}
    if node["tags"]:
        props["Tags"] = node["tags"]
    out = {"className": cls, "name": node["name"]}
    if props:
        out["properties"] = props
    if node["children"]:
        out["children"] = [convert(c) for c in node["children"]]
    return out

model = convert(tree)
model.pop("name", None)
os.makedirs(os.path.join(ROOT, "map"), exist_ok=True)
path = os.path.join(ROOT, "map", "Course.model.json")
text = json.dumps(model, ensure_ascii=False, indent=1)
if "--check" in args:
    same = os.path.exists(path) and open(path, encoding="utf-8").read() == text
    print("baked map is up to date" if same else "FAIL: map/Course.model.json is out of date. Run: python3 tools/bake_map.py")
    sys.exit(0 if same else 1)
with open(path, "w", encoding="utf-8") as f:
    f.write(text)

def count(n):
    return 1 + sum(count(c) for c in n.get("children", []))
print(f"baked {'short' if short else 'full'} course: {count(model)} instances -> {os.path.relpath(path, ROOT)}")
