//
//  ExternalizeSpec.swift
//  Externalize
//
//  LeeoKit 계약(LeeoAppSpec) 준수 — 이 앱의 공통 기능 설정값 단일 소스.
//  피드백·리뷰·진단 구현은 전부 LeeoKit 에 있고, 앱은 이 설정만 제공한다.
//
//  ⚠️ recordType/구독 ID는 CloudKit Dashboard·기존 사용자 기기와의 계약이다 — 변경 금지.
//

import Foundation
import LeeoKit

enum ExternalizeSpec: LeeoAppSpec {
    static let appName = "뇌모리"
    static let developerEmail = "leeo@kakao.com"

    /// 공용 피드백 허브(FeedbackHub)로 수집 — appIdentifier(번들 ID)로 앱을 구분한다.
    /// 컨테이너 권한은 Config/Externalize.entitlements 에 있다 — 빼면 CKContainer 를 만드는 순간 앱이 죽는다.
    static let feedback = LeeoFeedbackConfig(
        containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
        appIdentifier: "com.devkoan.externalize"
    )

    /// 개인정보·지원 페이지 (LeeoKit 3.x 부터 필수). APPSTORE.md (한국어 절) 에 적힌 주소를 그대로 쓴다.
    static let legal = LeeoLegalConfig(
        privacyURL: URL(string: "https://m1zz.github.io/Externalize/privacy.html")!,
        supportURL: URL(string: "https://m1zz.github.io/Externalize/support.html")!,
        marketingURL: URL(string: "https://m1zz.github.io/Externalize/")!
    )

    /// 수익모델 (LeeoKit 3.x 부터 필수) — 인앱 결제가 없는 무료 앱.
    static let monetization = LeeoMonetization.free

    /// 백업 금고가 함께 떠 두는 공유 저장소 (위젯과 나누는 메모).
    static let appGroups = ["group.com.devkoan.externalize"]

    /// 적은 내용은 이 기기에만 둔다 — 스토어 글과 개인정보처리방침이 그렇게 약속한다.
    static let vaultUsesICloud = false

    /// 팁(개발자 응원하기) — 결제 계약이 없는 무료 앱이라 혼자 돈다. 앱을 열 때 `startStandalone()` (ExternalizeApp).
    /// 상품은 작은 것부터. 소모성이고 기능을 열지 않는다. App Store Connect 에 아직 없으면 줄·카드가 서지 않는다.
    @MainActor static let tipJar = LeeoTipJar(config: LeeoTipJarConfig(productIDs: [
        "com.devkoan.externalize.tip.small",
        "com.devkoan.externalize.tip.medium",
        "com.devkoan.externalize.tip.large",
    ]))

    /// 익명 사용 통계 → FeedbackHub(CloudKit). 기본값(Noop)이면 부트스트랩이 아무것도 보내지 않는다.
    static let analytics: any LeeoAnalytics = LeeoUsageAnalytics(spec: ExternalizeSpec.self)
}
