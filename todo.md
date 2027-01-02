# TODO

- [x] Git 저장소 초기화 및 .gitignore 추가
- [x] GitHub public 레포 생성 및 초기 커밋 푸시
- [x] 한국어 지원 (Shared/Localizable.xcstrings, AppShortcuts.xcstrings)
- [x] 온보딩 화면 (첫 실행 시 표시, 툴바 ? 버튼으로 다시 보기)
- [x] 한국어 앱 이름 뇌모리 (Shared/InfoPlist.xcstrings)
- [ ] 실기기에서 Siri 한국어 문구("뇌모리에 기억해") 동작 확인
- [ ] 앱 아이콘 교체
- [x] 결제(IAP·페이월·무료 한도) 제거 — 완전 무료
- [x] iPhone 전용 (iPad 미지원)
- [x] GitHub Pages: 소개·지원·개인정보처리방침 (docs/)
- [ ] App Store Connect: 가격 무료, 앱 개인정보 '데이터 수집 안 함', 연령 등급 설문
- [x] 리젝 대응 2.3.8: 스토어 이름에 두 이름 병기 (ko 뇌모리 (Externalize), en Externalize (뇌모리))
- [x] 리젝 대응 1.5: 지원 페이지에 이메일 문의 추가
- [x] 빌드 번호 4로 올리고 아카이브 (1.0 (4))
- [ ] App Store Connect: 이름·부제 반영, 지원 URL을 Pages 주소로 교체, 1.0 (4) 업로드 후 재제출

### 아이폰 듀오 대응 (2026-10-30, Xcode 27.1 · 듀오 시뮬레이터 빌드 성공 · 접힌 바깥 화면은 그대로인 것 확인 · 펼친 배치 화면은 시뮬레이터 과부하로 못 봄 · 실기기 확인 안 함)
- [x] 앱 루트에 `.foldAware()` (LeeoKit Fold): 시트 · 알림창이 접힌 선을 비킨다
- [x] 펴면 왼쪽(세로면 아래) 목록 + 입력 줄 | 오른쪽(위) 고른 생각의 세 가지 끝내기(했어요 · 시간 정하기 · 버리기). 누르면 시트 대신 오른쪽이 바뀐다. 고른 줄은 색이 든다
- [x] 아무것도 안 고르면 맨 위 생각, 다 끝내면 오른쪽에 잠금화면 위젯 안내(`WidgetTip`)가 선다(빈 판 없음)
- [x] 결정 시트와 오른쪽 판이 같은 `MemoDecisionCard` 를 쓴다
- [x] 정리하기 · 첫 안내는 `.foldConfined()`. 툴바의 취소 · 닫기에 아이콘. 새 문자열 없음
- [ ] 가로로 편 화면 · 실기기 확인
- 확인: 듀오 시뮬레이터에서 `-FoldPretend` 로 실행하면 세로로 편 배치. 그 인자 없이면 지금 화면 그대로

## 중국 본토 AI 규정 대응 (2026-11-17)
- [x] 중국 본토 App Store 계정이면 AI 생성 기능을 감춤(`ChinaMainlandGate`, Storefront CHN · 모르면 기기 지역 CN)
- [ ] 다음 버전 제출
- [ ] App Store Connect → 앱 → 일반 → App Compliance: AI-Generated or Synthetic Content "No", Security Assessment "No" (2027-01-31 까지)

## 첫 출시 2026.53.1 (2027-01-02)
- [x] LeeoKit 4.9.0, 설정에 의견 · 앞으로 만들 기능 · 데이터 안내, 축하와 답장 카드
- [x] 핵심 기능 시험(ExternalizeTests)과 docs/core-features.json
- [x] 지원 · 개인정보 페이지를 지금 앱에 맞게 (옛 "24시간 뒤 자동 삭제" 설명 제거, 24개 언어)
- [ ] 알림이 실제로 오는지 기기에서 확인 (핵심 기능 notify, DeployBar 카드에서 체크)
- [ ] App Store Connect: 연령 등급 · 콘텐츠 권한 · 개인정보 라벨 · 중국 본토 물음 둘
- [ ] 첫 화면 제목의 앱 이름 빼기, 작은 글씨(.caption)를 본문 크기로 — 스토어 그림 24개 언어를 다시 찍어야 해서 다음 버전에
- [ ] 2026-10-06 거절(4.3(a) 스팸, 계정 경고 포함) — 10-09 에 개념을 바꾼 뒤 아직 다시 내지 않았다. 달라진 점을 적은 답장과 함께 낼지 사용자가 정한다
- [x] 아이콘: 507 을 빼고 쪽지에 적은 것을 주황 줄로 지우는 그림으로 (사용자가 시안 "다" 를 고름)
