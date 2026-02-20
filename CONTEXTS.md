# 프로젝트 설계 및 문맥 (CONTEXTS)

## 1. 파일/디렉토리 구조 및 역할
- `lib/main.dart`
  - 앱의 진입점(entry point)이자, 전역 테마 및 라우팅을 관리합니다.
  - 홈 화면(`InventoryHomePage`), 대시보드 및 각 탭 화면과 로컬 스토리지 기반 상태 관리를 통제합니다.

## 2. 디자인 시스템 및 컨벤션 (규칙)

- **토스 디자인 시스템(TDS) 도입** (2026-02-20 변경)
  - 주 색상(Primary Color): 토스 블루 (`#3182F6`)
  - 배경색: 토스 그레이 (`#F2F4F6`)
  - 앱 전역 환경(`scaffoldBackgroundColor`, `colorScheme`, UI 아이콘 색상) 등에 위 시스템 색상을 적용합니다.
  - **TdsListRow 컴포넌트 작성 및 적용:** Flutter의 기본 `ListTile`을 대체하여 TDS ListRow 디자인 규격을 따르는 커스텀 위젯인 `TdsListRow`(파일: `lib/tds_list_row.dart`)를 생성하여 활용 중입니다. 좌측(아이콘), 중앙(`TdsListRowTexts` - 2줄), 우측(부가요소/상호작용) 형태로 일관되게 배치합니다.
  - **TdsTab 컴포넌트 작성 및 하단 탭 적용:** 기존 `NavigationBar` 대신, 사용자 정의 `TdsTab`(파일: `lib/tds_tab.dart`) 위젯을 하단 탭(`isBottomNavigation: true`) 모드로 사용하여 TDS 디자인의 탭 인터페이스를 적용했습니다.

## 3. 주요 데이터 및 상태 흐름

- 전역 상태 대신 현재 `StatefulWidget` 과 `SharedPreferences`를 활용해 기기 내 로컬로 소모품 항목 목록과 청소 주기 목록 데이터를 영속화하고 있습니다.
- 향후 상태 공유가 복잡해지면 Provider 등 상태 관리 라이브러리로 분리하는 것을 고려할 수 있습니다.
- **화면 애니메이션 적용:** 하단 탭 스위칭 및 화면 제스처 스와이프 시 탭 슬라이드 애니메이션이 작동하도록 기존 `IndexedStack`을 `PageController`와 연동되는 `PageView` 기반으로 대체했습니다.
