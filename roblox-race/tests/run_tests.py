"""roblox-race 자동 테스트 실행기. 사용법: python3 tests/run_tests.py [luau 경로]
- 점수 계산 테스트 (tests/Scoring.test.luau)
- 코스 생성 검사: 긴 코스와 짧은 코스 각각 CourseBuilder를 Roblox 모형 위에서 실행
"""
import os, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LUAU = sys.argv[1] if len(sys.argv) > 1 else "luau"

def read(p):
    return open(os.path.join(ROOT, p), encoding="utf-8").read().replace("--!strict", "")

def run(path):
    r = subprocess.run([LUAU, path], capture_output=True, text=True)
    print(r.stdout.strip())
    if r.returncode != 0:
        print(r.stderr.strip())
    return r.returncode == 0

ok = run(os.path.join(ROOT, "tests", "Scoring.test.luau"))
for short in (False, True):
    cfg = read("src/shared/Config.lua").replace("Config.ShortCourse = false", f"Config.ShortCourse = {'true' if short else 'false'}")
    cb = read("src/server/CourseBuilder.lua")
    cb = cb.replace("require(ReplicatedStorage.Shared.Config)", "(function()\n" + cfg + "\nend)()")
    pf = "local PathFollow = (function()\n" + read("src/shared/PathFollow.lua") + "\nend)()\n"
    cb = cb.replace("return CourseBuilder", f'local SHORT_LABEL = "{"short" if short else "full"}"\n' + pf + read("tests/support/geometry_checks.luau"))
    src = read("tests/support/RobloxMock.luau") + "\n" + cb
    with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False, encoding="utf-8") as f:
        f.write(src)
    ok = run(f.name) and ok
    os.unlink(f.name)
# 게임 파일에 들어가는 구운 맵이 코드와 같은지
r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "bake_map.py"), "--check", "--luau", LUAU], capture_output=True, text=True)
print(r.stdout.strip() or r.stderr.strip())
ok = ok and r.returncode == 0
sys.exit(0 if ok else 1)
