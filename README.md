# Pocket Arcade

Pocket Arcade는 네 가지 Unity 2D 게임을 하나의 Android 앱에서 실행하는 팀 프로젝트입니다. 여러 앱을 오가며 게임을 찾는 번거로움을 줄이고, 게임 선택부터 결과 확인, 랭킹과 플레이 기록 조회까지 같은 앱에서 이어갈 수 있도록 설계했습니다.

이 문서는 Flutter–Unity 통합 코드가 있는 `juhyeong-Unity` 브랜치를 기준으로 설명합니다.

## 게임 구성

| 게임 | 게임 코드 | 플레이 방식 | Android 화면 방향 |
| --- | --- | --- | --- |
| 리듬 게임 (The Integration) | `RHYTHM` | 음악에 맞춰 입력하고 점수를 획득 | 가로 |
| 아케이드 슈팅 | `SHOOTER` | 플레이어를 조작해 적을 공격하고 점수를 획득 | 세로 |
| 슬라임 키우기 | `IDLE` | 젤리를 옮기며 슬라임을 키우고 골드를 생산 | 가로 |
| 플랫포머 | `PLATFORMER` | 이동과 점프로 장애물을 피해 스테이지를 진행 | 가로 |

게임 코드, 카드 이름, 화면 방향과 점수 단위는 [게임 카탈로그](https://github.com/juhyeong0926-fnlv/pocket_arcade/blob/juhyeong-Unity/lib/data/game_catalog.dart)에 정의합니다. 게임 코드는 Flutter의 게임 선택, Unity 로더의 씬 선택, Firestore의 기록 분류에 공통으로 사용합니다.

## 앱 동작 방식

1. Flutter 앱이 Firebase를 초기화합니다. Firebase Authentication이 익명 사용자 ID를 발급하고, 첫 방문 시 앱에서 닉네임을 설정합니다.
2. 사용자는 하단 탭에서 게임, 랭킹, 내 기록, 설정 화면을 이동합니다.
3. 게임 카드를 누르면 Flutter가 게임별 방향과 Unity 화면을 준비하고 `GameLoader.LoadGame`에 실행 요청을 보냅니다. Unity가 해당 게임의 준비를 알리면 Flutter가 화면 표시 시점에 맞춰 시작 신호를 보냅니다.
4. 게임 결과는 Unity 메시지 또는 게임별 점수 파일에서 읽습니다. Flutter 결과 화면에 점수를 표시하고 Firestore에 플레이 기록을 저장합니다. 슬라임 키우기는 `GoldProduction.json`의 `totalGoldProduced`를 점수로 사용합니다.
5. 랭킹 화면은 Firestore의 변경을 구독하고 `StreamBuilder`를 통해 최신 목록을 반영합니다. 게임 화면을 나가면 Flutter에서 Unity에 종료 요청을 보내고 공통 화면의 세로 방향을 복원합니다.

## 아키텍처

| 구성 | 역할 |
| --- | --- |
| Flutter · Dart | 게임 선택과 하단 탭, 닉네임, 결과, 랭킹, 개인 기록 및 설정 화면 |
| Unity | 게임 씬, 입력 및 게임 규칙, 점수 산정, Flutter 요청을 받아 게임을 전환하는 `GameLoader` |
| Android · Gradle | Flutter 앱과 Unity가 내보낸 `:unityLibrary` 모듈을 함께 빌드 |
| `flutter_embed_unity` | Flutter 화면에 Unity를 표시하고 Flutter와 Unity 사이의 메시지를 전달 |
| Firebase Authentication · Cloud Firestore | 익명 계정 식별, 닉네임 등록, 플레이 기록 저장, 게임별 최고점과 랭킹 조회 |

Unity 에디터에서 Android 모듈을 내보내면 `android/unityLibrary/`가 생성됩니다. Flutter의 Android Gradle 설정이 이를 빌드에 포함합니다. `packages/flutter_embed_unity_6000_0_android/`는 `pubspec.yaml`에서 로컬 의존성으로 지정한 Android 런타임 플러그인입니다.

### 점수 및 랭킹 데이터

Flutter는 Firebase SDK로 Firestore를 호출합니다. [점수 저장소](https://github.com/juhyeong0926-fnlv/pocket_arcade/blob/juhyeong-Unity/lib/backend/score_repository.dart)는 트랜잭션으로 플레이 기록을 추가하며 첫 기록이거나 기존 최고점을 넘은 경우 게임별 최고점 문서도 갱신합니다. 랭킹은 최고 점수 내림차순, 같은 점수에서는 갱신 시각 오름차순으로 조회합니다.

| Firestore 경로 | 용도 |
| --- | --- |
| `users/{uid}` | 사용자 프로필과 닉네임 |
| `nicknames/{nickname}` | 닉네임 중복 방지용 등록 문서 |
| `users/{uid}/records/{recordId}` | 사용자별 플레이 기록 |
| `games/{gameCode}/highScores/{uid}` | 게임별 사용자 최고점과 랭킹 조회 |

보안 규칙과 쿼리 인덱스는 [firestore.rules](https://github.com/juhyeong0926-fnlv/pocket_arcade/blob/juhyeong-Unity/firestore.rules), [firestore.indexes.json](https://github.com/juhyeong0926-fnlv/pocket_arcade/blob/juhyeong-Unity/firestore.indexes.json)에서 관리합니다.

## 프로젝트 구조

```text
pocket_arcade/
├── lib/
│   ├── main.dart, app.dart           # Firebase 초기화와 Flutter 앱 진입점
│   ├── data/game_catalog.dart        # 게임 코드, 카드 이름, 화면 방향
│   ├── screens/                     # 게임·결과·랭킹·내 기록·설정 화면
│   ├── widgets/unity_game_view.dart  # Unity 로딩, 실행·종료 신호
│   ├── backend/                     # 점수 메시지 해석, Firestore 저장·조회
│   └── services/                    # 개인 기록 조회, Unity 점수 파일 읽기
├── android/
│   ├── app/                         # Android 앱과 네이티브 연결 코드
│   └── unityLibrary/                # Unity 내보내기로 생성하는 로컬 Gradle 모듈
├── packages/
│   └── flutter_embed_unity_6000_0_android/
├── firestore.rules
├── firestore.indexes.json
└── pubspec.yaml
```

## Android에서 실행

**필요 환경** · Git, Android Studio와 Android SDK, Dart `^3.13.2`를 충족하는 Flutter SDK, 팀 Unity 프로젝트에 맞는 Unity 에디터와 Android Build Support, USB 또는 무선 디버깅이 설정된 Android 기기. 앱의 최소 Android API는 26입니다.

1. 저장소 접근 권한이 있는 계정으로 Flutter 코드를 내려받습니다.

   ```powershell
   git clone --branch juhyeong-Unity https://github.com/juhyeong0926-fnlv/pocket_arcade.git
   cd pocket_arcade
   flutter doctor -v
   flutter pub get
   ```

2. Unity Version Control에서 팀의 Unity 프로젝트를 엽니다. 네 게임을 함께 테스트하려면 네 게임과 공통 로더가 모두 들어 있는 통합 버전을 사용합니다.
3. Unity의 **File → Build Profiles**에서 **Android**로 전환하고 **Export Project**를 켭니다. 빌드 씬 목록에 공통 로더 씬과 테스트할 게임 씬이 들어 있는지 확인한 뒤 Unity 프로젝트에 포함된 Flutter용 Android 내보내기 기능을 실행합니다. 완료 후 Flutter 저장소에서 `android/unityLibrary/build.gradle`이 있는지 확인합니다.
4. Android Studio에서 `pubspec.yaml`이 있는 Flutter 루트 폴더를 열고, 연결한 기기를 선택해 `lib/main.dart`를 실행합니다. 터미널에서도 실행할 수 있습니다.

   ```powershell
   flutter devices
   flutter run -d <기기-ID> -t lib/main.dart
   ```

5. 게임 카드에서 올바른 게임이 열리는지 확인합니다. 한 판을 완료한 뒤 결과 화면, 랭킹, 내 기록이 같은 점수를 반영하는지 확인합니다. 슬라임 키우기는 게임을 나갈 때 골드 생산량이 반영되는지 확인합니다.

팀 Firebase 프로젝트를 사용하면 점수와 닉네임이 그 프로젝트에 저장됩니다. 별도 Firebase 환경에서 테스트할 때는 Android 앱 등록, Firebase 구성 파일, 익명 인증, Firestore 규칙 및 인덱스를 해당 환경에 맞춰 설정합니다.

## 팀 협업

- **GitHub**에서 Flutter 앱, Android 연결 코드, Firebase 규칙과 인덱스를 관리합니다. 기능 브랜치를 내려받아 로컬 테스트 브랜치에서 검증한 뒤 변경을 검토합니다.
- **Unity Version Control**에서 Unity 씬, 에셋, 게임 코드 및 공통 로더를 관리합니다. `android/unityLibrary/`는 로컬 생성물이므로 GitHub에 올리지 않습니다.
- 특정 게임의 Unity 브랜치를 내보낸 결과는 그 브랜치의 내용만 포함합니다. 같은 위치에 다른 브랜치를 내보내면 이후 Flutter 빌드는 새로 생성된 모듈을 사용합니다. 네 게임이 모두 필요한 통합 테스트는 Unity 통합 브랜치에서 다시 내보낸 뒤 진행합니다.
- 재내보내기 중 캐시 파일 접근 오류가 발생하면 실행 중인 앱과 빌드를 종료한 뒤, 생성된 Unity 모듈의 이전 빌드 산출물을 정리하고 다시 내보냅니다.
