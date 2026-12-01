# 13주차 과제 (집중 앱)

## 1. 교재 내용 정리 (16.2 ~ 16.3절)

테스트는 확인하려는 범위에 따라 나뉜다.
- 단위 테스트: 화면 없이 함수나 로직의 계산·분류 결과만 확인한다.
- 위젯 테스트: 버튼을 누르거나 값을 입력했을 때 화면 UI가 잘 바뀌는지 확인한다.
- 통합 테스트: 여러 화면을 거쳐 이어지는 전체 흐름을 확인한다.

테스트 하나는 보통 AAA 순서로 작성한다.
- Arrange(준비): 테스트에 필요한 초기 상태나 입력값을 만든다.
- Act(실행): 확인할 함수 호출이나 사용자 동작을 수행한다.
- Assert(검증): 예상한 결과와 실제 결과를 비교해 통과 여부를 판단한다.

## 2. 내 앱 사례 적용

관련 PRD 내용:
외부 앱(인스타그램, 유튜브 등)에서 공유하기를 누르면 공유된 텍스트에서 URL과 제목을 자동으로 추출해 링크 추가 입력창에 채워 넣는다.

사례 1 (정상 입력 - 유튜브 공유 텍스트)
- 준비: `"성수동 숨은 파스타 맛집 투어 https://youtu.be/abc123XYZ"` 문자열 준비
- 실행: `ShareIntentParser.parse(rawText: ...)` 호출
- 검증: URL은 `https://youtu.be/abc123XYZ`, 제목은 `성수동 숨은 파스타 맛집 투어`, 플랫폼은 `youtube`로 나오는 것을 기대했고, 실제 결과도 동일해 통과

사례 2 (URL이 없는 입력)
- 준비: 빈 문자열 `""`, 공백 `"   "`, 일반 텍스트 `"그냥 메모 텍스트입니다"` 준비
- 실행: `ShareIntentParser.parse(rawText: ...)` 호출
- 검증: 링크가 없으므로 에러 없이 `null`을 반환해야 하며, 3건 모두 `null`이 나와 통과

## 3. 실행 출력

실행 명령:
```powershell
cd my_first_app
dart run test/share_intent_parser_test.dart
```

출력 결과:
```text
[PASS] 순수 Instagram URL만 공유될 때 URL과 플랫폼을 추출하고 제목은 비워둔다
[PASS] 유튜브 공유 텍스트(제목 + URL)에서 URL과 추천 제목을 정확히 분리한다
[PASS] EXTRA_SUBJECT가 함께 전달되면 subject를 추천 제목으로 우선 사용한다
[PASS] 여러 줄 텍스트와 닫는 괄호/문장부호가 붙은 URL을 안전하게 정제한다
[PASS] 빈 문자열이나 URL이 없는 텍스트는 null을 반환한다
TOTAL: 5, PASSED: 5, FAILED: 0
```

참고 (실행 환경 문제):
처음에 `flutter test test/share_intent_parser_test.dart`로 실행했는데, Windows 보안 정책(Smart App Control)이 `flutter_tester.exe` 실행을 막아서 오류가 났다. 그래서 순수 Dart 함수만 분리해 `dart run`으로 단위 테스트를 돌려 확인했다. 나중에 `flutter test`로 위젯 테스트까지 돌리려면 Windows 보안 설정에서 Flutter SDK 경로를 허용해야 한다.

## 4. 검사 방식 선택 이유

공유 텍스트에서 URL과 제목을 분리하는 로직은 화면을 띄우지 않아도 입력과 결과만으로 맞는지 확인할 수 있어서 단위 테스트를 선택했다.

실제로 안드로이드 에뮬레이터에서 유튜브 공유를 눌렀을 때 바텀시트가 열리는지는 직접 앱을 켜서 수동으로 확인했다. 나중에 바텀시트에 글자가 자동으로 채워지는 화면 반응까지 자동 테스트로 옮긴다면 위젯 테스트를 쓰는 게 맞다.

## 5. 관련 파일 및 커밋

- 스킬 경로: `.agents/skills/check-my-feature/SKILL.md`
- 테스트 파일: `my_first_app/test/share_intent_parser_test.dart`
- 커밋 링크: https://github.com/seoyuni915/ZipJoong/commit/975f94257e25daad720e52de9c0e6f2e955adc25
