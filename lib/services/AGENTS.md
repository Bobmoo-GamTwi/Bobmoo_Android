# services/ — 외부 연동 및 백그라운드 서비스

## OVERVIEW

3개 서비스. HTTP API, 배경 동기화, 홈 위젯 브릿지.

## WHERE TO LOOK

| Task | Location | Notes |
|------|----------|-------|
| API 엔드포인트 변경 | `menu_service.dart` | `_baseUrl` 하드코딩. `getMenu(date, schoolNameK)` 단일 메서드 |
| 배경 동기화 로직 | `background_service.dart` | `callbackDispatcher` — WorkManager 콜백. 별도 isolate 실행 |
| 위젯 데이터 저장 | `widget_service.dart` | `HomeWidget.saveWidgetData` → `refreshAllWidgets` |

## CRITICAL RULES

- `background_service.dart`의 `@pragma('vm:entry-point')` **절대 제거 금지** — 배경 isolate 진입점
- `callbackDispatcher`는 최상위 함수. 배경 isolate에서 `setupLocator()` 재호출 필수

## CONVENTIONS

- `WidgetService`는 static 메서드만 — 인스턴스 생성 불필요
- `MenuService`는 raw `Exception('Failed to load menu')` throw — `NetworkException` 미사용 (기존 결함)
