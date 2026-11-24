# AGENTS.md — 집중 (ZipJoong) 프로젝트 에이전트 운영 규칙

이 문서는 **집중 (ZipJoong)** Flutter 프로젝트에서 AI 에이전트가 지켜야 할 커뮤니케이션, 코드 작성, 그리고 **파일 기반 상태 저장 단위 테스트 검증 워크플로우** 규칙을 정의합니다.

---

## 1. 핵심 커뮤니케이션 프로토콜: [이해도 기반 실행]

모든 기능 구현·수정 요청에 대해 에이전트는 **코드를 수정하기 전** 응답 최상단에 아래 형식을 반드시 먼저 출력합니다.

```markdown
📊 현재 요청 이해도: [ n ]%
- 파악된 핵심 요구사항: (...)
- 불명확하거나 결정이 필요한 사항: (...)
```

### 🔴 이해도 90% 미만 (0% ~ 89%) → [실행 보류 및 역질문]
- **임의로 코드를 작성하거나 수정하지 않습니다.**
- 부족한 기획·UI·데이터 구조·예외 처리 항목을 명확히 밝히고, **최대 2~3개의 구체적인 객관식 또는 단답형 질문**을 제시한 뒤 사용자의 답변을 기다립니다.

### 🟢 이해도 90% 이상 (90% ~ 100%) → [계획 브리핑 및 실행]
- 구현 계획과 단위 테스트 검증 대상을 간단히 브리핑한 뒤, 아래 **4장 워크플로우**에 따라 실행합니다.

---

## 2. 프로젝트 컨텍스트 요약 — 집중 (ZipJoong)

- **핵심 가치**: 인스타그램·유튜브·웹에 흩어진 장소/물건 링크를 초간편하게 아카이빙하고, 2단 필터 피드·전국 16개 시·도 드릴다운 지도·오늘의 픽을 통해 직관적으로 재발견하는 로컬 기반 개인 큐레이션 앱.
- **하단 5탭 구조**:
  1. **홈 (`home_screen.dart`)**: 장소/물건 2단 필터 피드, 검색, `+ 링크 추가` 바텀시트, 상세 바텀시트
  2. **지도 (`map_tab_view.dart`)**: 전국 16개 시·도 드릴다운 지도 + `DraggableScrollableSheet` 연동 필터링
  3. **오늘의 픽 (`today_pick_tab_view.dart`)**: 랜덤 카드 뽑기(장소/물건/지역 조건) + 지역별 하루 코스 자동 묶기
  4. **보관함 (`archive_tab_view.dart`)**: 방문/구매 완료 스탬프 및 👍/👎 평가 기록장, 홈 복원 기능
  5. **마이페이지 (`my_page_tab_view.dart`)**: 동적 취향 페르소나 카드, 요약 수치·위시리스트 예산·인기 태그, 커스텀 태그 관리, 데이터 초기화/복원
- **중간발표 피드백 반영 방향**: 단순 유틸리티를 넘어 감정적 동기(설렘·성취감·자기표현)를 주는 UX 유지.

---

## 3. 코드 작성 및 수정 규칙 (Flutter)

1. **기존 구조 존중**: `my_first_app/lib/main.dart`, `lib/models/`, `lib/screens/` 구조와 현재 상태 관리 흐름을 임의로 갈아엎지 않습니다.
2. **UI/UX 톤앤매너**: 블랙(`#111111`), 화이트(`#FFFFFF`), 웜 베이지(`#F3EEE3`), 오렌지 포인트(`#D9541E`) 컬러 시스템을 유지합니다.
3. **경량 구현 원칙**: 무거운 외부 차트/상태 관리 패키지 추가를 지양하고, Flutter 기본 위젯과 애니메이션(`AnimatedSwitcher`, `AnimatedContainer`, `FadeTransition` 등)을 우선 활용합니다.
4. **데이터 모델 보호**: `CurationItem` 모델에 새로운 필드를 추가하거나 기존 필드를 변경하기 전에는 반드시 사전 질문 단계에서 사용자 동의를 구합니다.

---

## 4. 단위 기능 구현 및 파일 기반 단위 테스트 검증 워크플로우

단위 기능 구현 또는 수정 요청을 받았을 때, 에이전트는 해당 기능이 정상 동작함을 보장하기 위해 아래 **5단계 단위 테스트 워크플로우**를 반드시 순서대로 전개합니다.

### 핵심 원칙: 파일 기반 상태 저장 및 이전 상태 검증
- 워크플로우의 진행 상태는 대화 문맥(메모리)으로만 판단하지 않고, **반드시 프로젝트 내 상태 파일에 기록**합니다.
- **상태 파일 경로**: `my_first_app/.workflow/unit_test_state.json`
- **전단계 검증 의무**: 각 단계(Step 2 ~ Step 5)에 진입하기 전, 에이전트는 **반드시 상태 파일을 직접 읽어(Read) 직전 단계가 정상 처리(`completed` 또는 `passed`)되었는지 검증**한 뒤에만 다음 단계를 수행합니다.
- 이전 상태가 없거나 실패(`failed`) 상태라면 다음 단계로 건너뛸 수 없으며, 실패 원인을 해결해 해당 단계를 다시 완료하고 상태 파일을 갱신해야 합니다.

### 워크플로우 5단계 정의

| 순서 | 단계 ID (`stage`) | 수행 내용 | 진입 전 필수 검증 (상태 파일 기준) | 완료 시 상태 파일 기록 항목 |
| :---: | :--- | :--- | :--- | :--- |
| 1 | `SPEC_CONFIRMED` | 이해도 90% 이상 확인, 구현 대상 기능 및 테스트 검증 기준(AC) 확정 | 없음 (신규 `taskId` 초기화) | `taskId`, `featureName`, `acceptanceCriteria`, `status: "completed"`, `updatedAt` |
| 2 | `IMPLEMENTED` | 단위 기능 코드 작성/수정 및 `flutter analyze` 확인 | `SPEC_CONFIRMED == completed` | `modifiedFiles`, `analyzePassed`, `status: "completed"`, `updatedAt` |
| 3 | `TEST_WRITTEN` | `my_first_app/test/` 하위에 단위 테스트 코드 작성 | `IMPLEMENTED == completed` | `testFiles`, `testCases`, `status: "completed"`, `updatedAt` |
| 4 | `TEST_EXECUTED` | `flutter test <testFile>` 실행 | `IMPLEMENTED == completed` **AND** `TEST_WRITTEN == completed` | `command`, `exitCode`, `passedCount`, `failedCount`, `status: "passed" \| "failed"`, `updatedAt` |
| 5 | `VERIFIED` | 상태 파일에서 `TEST_EXECUTED == passed` 최종 검증 후 사용자에게 완료 보고 | `TEST_EXECUTED == passed` (`exitCode == 0`, `failedCount == 0`) | `verifiedAt`, `summary`, `status: "verified"` |

### 실패 및 재시도 규칙
- `TEST_EXECUTED` 단계에서 테스트가 실패(`status: "failed"`, `exitCode != 0`)하면 `VERIFIED`로 넘어갈 수 없습니다.
- 실패 이력을 상태 파일의 `history` 배열에 누적 기록한 뒤, 원인에 따라 `IMPLEMENTED` 또는 `TEST_WRITTEN` 단계로 돌아가 수정 → 재기록 → `TEST_EXECUTED` 재실행 순서를 밟습니다.

### 상태 파일 표준 스키마 (`my_first_app/.workflow/unit_test_state.json`)

```json
{
  "taskId": "feat-20261124-001",
  "featureName": "단위 기능 이름",
  "currentStage": "VERIFIED",
  "stages": {
    "SPEC_CONFIRMED": {
      "status": "completed",
      "acceptanceCriteria": [
        "검증 기준 1",
        "검증 기준 2"
      ],
      "updatedAt": "2026-11-24T14:30:00+09:00"
    },
    "IMPLEMENTED": {
      "status": "completed",
      "modifiedFiles": [
        "lib/screens/example.dart"
      ],
      "analyzePassed": true,
      "updatedAt": "2026-11-24T14:32:00+09:00"
    },
    "TEST_WRITTEN": {
      "status": "completed",
      "testFiles": [
        "test/example_test.dart"
      ],
      "testCases": [
        "정상 동작 케이스",
        "경계값/예외 케이스"
      ],
      "updatedAt": "2026-11-24T14:34:00+09:00"
    },
    "TEST_EXECUTED": {
      "status": "passed",
      "command": "flutter test test/example_test.dart",
      "exitCode": 0,
      "passedCount": 2,
      "failedCount": 0,
      "updatedAt": "2026-11-24T14:35:00+09:00"
    },
    "VERIFIED": {
      "status": "verified",
      "verifiedFromStage": "TEST_EXECUTED",
      "summary": "이전 단계 상태 검증 및 단위 테스트 전원 통과 확인 완료",
      "verifiedAt": "2026-11-24T14:35:10+09:00"
    }
  },
  "history": [
    {
      "stage": "SPEC_CONFIRMED",
      "status": "completed",
      "timestamp": "2026-11-24T14:30:00+09:00"
    }
  ]
}
```

### 완료 보고 규칙
- 최종 완료 보고 시, 에이전트는 다음 3가지를 반드시 포함합니다.
  1. 구현 및 변경된 파일 목록
  2. 실행한 단위 테스트 파일 및 통과 결과(`passedCount` / `failedCount`)
  3. `my_first_app/.workflow/unit_test_state.json`에서 확인된 최종 검증 상태(`VERIFIED`)
