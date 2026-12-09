# 스노우 루프 레이스 (Roblox)

눈 덮인 겨울 마을의 지붕과 굴뚝 사이를 달리고 점프하는 로블록스 레이스 게임의 1차 버전이에요.
휴대폰으로 접속해서 2~8명이 함께 달리는 걸 기준으로 만들었어요.

![코스 구간별 모습](docs/course-map.png)

## 1차 버전에 들어 있는 것

| 기능 | 설명 |
|---|---|
| 조작 | **레이스 중 자동으로 달려요.** 화면 탭 = 점프, 공중에서 한 번 더 탭 = 2단 점프, 좌우로 밀기 = 줄 바꾸기(왼쪽·가운데·오른쪽). PC는 스페이스 = 점프, A/D 또는 ←/→ = 줄 바꾸기. 코너는 길을 따라 자동으로 꺾고, 카메라가 뒤에서 따라와요. 로비에서는 원래처럼 조이스틱으로 걸어요 |
| 자동 경기 진행 | 로비 대기 15초 → 3·2·1 카운트다운 → 레이스 → 결과 → 다시 로비 |
| 개인전 | 2명 이상이면 시작. 결승 순서대로 순위, 1등은 `우승` +1 |
| 팀 대항전 | 4명 이상이면 개인전과 번갈아 나와요. 빨간목도리팀/초록목도리팀 자동 배정, 순위 점수(10·8·6·5·4·3·2·1) 합산 |
| 타임어택 | 혼자 접속했을 때. 개인 최고 기록 저장 |
| 코스 (긴 코스) | 12구간, 코너 12곳, 약 1,370 스터드 (순수 달리기 62초, 실제 완주 약 1분 40초~2분): 굴뚝 피하기 → 지붕 계단 오르기 → 박공지붕·풍향계 → 고드름 발판 → 징검다리 지붕 → 좁은 용마루 → 얼음 미끄럼 → 갈림길 → 눈 트램펄린 → 풍차 지붕 → 나무 계단 → 내리막 지붕 → 골목 위 나무다리 → 굴뚝 피하기 2 → 징검다리 2 → 얼음 미끄럼 2 → 고드름 2 → 지붕 계단 → 연기 점프대 → 썰매 직선 → 결승 |
| 체크포인트 | 지붕에서 아래 골목으로 떨어지면 마지막 체크포인트에서 바로 다시 시작 (아이도 완주 가능) |
| 모바일 UI | 큰 글씨 안내 배너, 카운트다운, 타이머, 결과표 |

숫자(시간, 속도, 팀 이름, 점수)는 전부 `src/shared/Config.lua` 한 파일에서 바꿀 수 있어요.
`Config.ShortCourse = true`로 바꾸면 박공지붕·갈림길을 빼고 계단·발판을 줄인 **어린이용 짧은 코스**가 돼요.

| | 긴 코스 (기본) | 짧은 코스 |
|---|---|---|
| 길이 | 약 1,370 스터드 | 약 310 스터드 |
| 예상 완주 (어른) | 1분 40초~2분 | 25~40초 |
| 예상 완주 (아이) | 2분~2분 30초 | 35~60초 |
| 코너 / 계단 | 12곳 / 지붕 오르막 5단·3단, 나무 10단, 내리막 4단 | 4곳 / 지붕 3단 + 나무 6단 |

### 점프 거리 검증 (중력 196.2, 점프 파워 50, 2단 점프 45, 달리기 속도 22)
- 1단 점프: 높이 약 6.4칸, 거리 약 11칸
- 2단 점프: 높이 약 11.5칸, 거리 최대 약 18칸
- 코스에서 가장 넓은 틈 6칸, 가장 높은 지붕 계단 3칸, 굴뚝 장애물 3.5칸, 썰매 징검다리 틈 5.3칸 → **1단 점프만으로 모두 넘을 수 있고**, 2단 점프는 실수했을 때 만회용이에요
- 12칸 높은 지붕은 2단 점프(11.5칸)로도 못 올라가서 연기 점프대를 꼭 밟아야 해요 (지름길 방지)

## Studio 처음 쓰는 분을 위한 실행 방법 (가장 쉬운 길)

1. [create.roblox.com](https://create.roblox.com)에서 로블록스 계정으로 로그인하고 **Roblox Studio**를 설치해요 (윈도우 또는 맥 PC 필요).
2. 이 폴더의 `build/SnowRoofRace.rbxlx` 파일을 내려받아요.
3. Studio에서 **File → Open from File**로 그 파일을 열어요.
   - 맵이 파일 안에 들어 있어서 편집 화면에서 바로 보여요. 오른쪽 Explorer의 **Workspace → Course** 안에 로비(Lobby), 코스(Track), 자동 달리기 경로(RacePath)가 있어요.
   - 코스가 멀리 있어서 처음 화면엔 로비만 보일 수 있어요. Explorer에서 `Track`을 클릭하고 키보드 **F**를 누르면 카메라가 코스로 가요.
4. 위쪽 **Test** 탭 → **Play**를 누르면 혼자 타임어택으로 시작돼요.
5. 여러 명 테스트: **Test** 탭 → Clients and Servers에서 플레이어 수를 2~4로 고르고 **Start**.
6. 폰 화면 확인: **Test** 탭 → **Device**에서 iPhone/Android 기기를 골라요.

### 기록 저장을 Studio에서도 테스트하려면
Studio 상단 **File → Game Settings → Security → Enable Studio Access to API Services**를 켜요.
(게임을 먼저 **File → Publish to Roblox**로 한 번 올려야 이 메뉴가 켜져요.)

## 공개(출시)하기 전에 꼭 할 것

1. **File → Publish to Roblox**로 업로드
2. Creator Hub에서 **콘텐츠 등급 설문(Maturity & Compliance)** 작성. 2025년 말부터 설문이 없는 게임은 다른 사람이 못 들어와요.
3. 아이콘·썸네일·설명 넣기
4. 공개 설정(Privacy)을 Public으로 변경

## 맵을 직접 꾸미고 싶을 때 (태그 규칙)

맵은 `CourseBuilder.lua`가 만든 것을 `tools/bake_map.py`로 `map/Course.model.json`에 구워서 게임 파일에 넣어요.
Studio에서 바로 옮기고 꾸민 뒤 저장하면 돼요. 게임을 시작할 때 Workspace에 `Course`가 있으면 코드는 맵을 새로 만들지 않고 그대로 써요.
- 코스 모양을 크게 바꿨다면 `Course → RacePath` 안의 투명한 점(P001, P002…)도 새 길 가운데로 옮겨 주세요. 자동 달리기가 이 점들을 순서대로 따라가요.
- 짧은 코스를 쓰려면 `python3 tools/bake_map.py --short` 후 다시 빌드하거나, Workspace의 `Course`를 지우고 `Config.ShortCourse = true`로 두면 시작할 때 코드가 만들어요.

 코스 순서는 `buildCourse` 함수에서 `segCorner`, `segRoofSteps`, `segStairs` 같은 구간을 한 줄씩 넣고 빼서 바꿀 수 있어요. Studio에서 직접 맵을 만들려면:

새로 만든 부품은 **Tag Editor**(View → Tag Editor)로 아래 태그를 달면 동작해요.

| 태그 | 역할 | 추가 설정 |
|---|---|---|
| `Checkpoint` | 체크포인트 | Attribute `Index` (숫자, 출발대=0, 순서대로 1,2,3…). 발판의 앞쪽(LookVector)이 부활 시 바라보는 방향 |
| `FallZone` | 닿으면 체크포인트로 복귀 | CanCollide 끄기 |
| `Finish` | 결승선 | CanCollide 끄기 |
| `FallingTile` | 밟으면 떨어지는 발판 | |
| `JumpPad` | 점프대 | |
| `Booster` | 잠깐 빨라짐 | |
| `Spinner` | 회전 막대 (HingeConstraint 모터 필요) | |

로비 스폰 위치는 이름이 `LobbySpawn`인 SpawnLocation이에요.
`Course` 안에 `RacePath` 폴더가 없으면 자동 달리기를 끄고 원래 조이스틱 조작으로 달려요.

## 자동 테스트

```
python3 tests/run_tests.py            # luau가 PATH에 있을 때
```
- 순위·팀 점수 계산 15개 검사 (`tests/Scoring.test.luau`)
- 자동 달리기 시뮬레이션: 왼쪽·가운데·오른쪽 줄, 계속 줄 바꾸기 각각 결승까지 지붕 밖으로 안 나가는지, 갈림길에서 낭떠러지(가운데)로 안 가는지
- 코스 생성 검사 (긴 코스·짧은 코스 각각): 체크포인트 번호 순서, 결승선 1개, 모든 코스 부품이 낙하 복귀 구역 위에 있는지, 코스 밖 낮은 지붕에 떨어져도 복귀되는지

물리(점프·충돌)와 화면은 Studio에서만 확인할 수 있어요. `docs/STUDIO_CHECKLIST.md` 참고.

## 개발자용 (Rojo)

코드는 [Rojo](https://rojo.space) 구조예요. VS Code + Rojo 플러그인을 쓰면 코드 수정이 Studio에 바로 반영돼요.

```
rojo serve            # Studio의 Rojo 플러그인에서 Connect
python3 tools/bake_map.py                 # 코드로 만든 맵을 map/Course.model.json에 굽기
rojo build -o build/SnowRoofRace.rbxlx   # 플레이스 파일 다시 만들기
```

```
src/
  shared/Config.lua                 설정값 (ReplicatedStorage.Shared)
  shared/Scoring.lua                순위·팀 점수 계산
  server/RaceServer.server.lua      경기 진행, 순위, 팀 점수, 기록 저장
  server/CourseBuilder.lua          겨울 마을 지붕 맵 자동 생성
  server/Obstacles.lua              고드름 발판
  shared/PathFollow.lua             자동 달리기 길 따라가기 계산
  client/RunnerController.client.lua 자동 달리기, 탭·2단 점프, 줄 바꾸기, 따라오는 카메라
  client/RaceUI.client.lua          화면 UI
  client/ObstaclesClient.client.lua 점프대, 부스터
```

## 2차에서 할 것
- 컵 모드(같은 방에서 3판 점수 누적 토너먼트)
- Creator Store 무료 집·트리 모델로 마을을 사진처럼 꾸미기
- 전체 랭킹 보드(OrderedDataStore)
