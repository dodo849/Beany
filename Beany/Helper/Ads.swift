//
//  Ads.swift
//  Beany
//
//  Created by DOYEON LEE on 12/2/26.
//

import SwiftUI
import GoogleMobileAds
import UserMessagingPlatform

enum AdUnit {
    // 개발 중에 실제 광고를 보거나 누르면 AdMob 정책 위반이라 Debug에서는 Google 공식 테스트 ID를 쓴다
    #if DEBUG
    static let recipeEditNative = "ca-app-pub-3940256099942544/3986624511"
    static let timerReadyNative = "ca-app-pub-3940256099942544/3986624511"
    #else
    static let recipeEditNative = "ca-app-pub-4841616732443181/7788533559"
    static let timerReadyNative = "ca-app-pub-4841616732443181/8934094260"
    #endif
}

/// 광고를 띄우기 전에 UMP로 사용자 동의를 받고 SDK를 시작한다.
/// 동의 화면은 유럽 등 동의가 필요한 지역에서만 뜨고, 그 밖의 지역은 바로 넘어간다.
@MainActor @Observable
final class AdConsent {
    static let shared = AdConsent()
    private(set) var canShowAds = false
    /// GDPR 지역에서는 사용자가 동의를 언제든 바꿀 수 있는 진입점을 앱에 둬야 한다
    private(set) var needsPrivacyOptions = false
    private var started = false

    func start() async {
        guard !started else { return }
        started = true
        // 동의 정보를 못 받아와도 이전 실행에서 받은 동의가 있으면 광고를 띄울 수 있다
        try? await ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters())
        try? await ConsentForm.loadAndPresentIfRequired(from: nil)
        await startAdsIfAllowed()
    }

    func presentPrivacyOptions() async {
        try? await ConsentForm.presentPrivacyOptionsForm(from: nil)
        await startAdsIfAllowed()
    }

    private func startAdsIfAllowed() async {
        needsPrivacyOptions = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        guard !canShowAds, ConsentInformation.shared.canRequestAds else { return }
        await MobileAds.shared.start()
        canShowAds = true
    }
}

/// 광고 자리마다 네이티브 광고를 앱 실행마다 한 번 불러온다. 못 받으면 광고 자리를 비워 둔다.
/// 한 광고 객체를 두 화면에 동시에 붙이면 노출이 잘못 기록되므로 자리마다 인스턴스를 따로 둔다.
@MainActor @Observable
final class NativeAdStore: NSObject, NativeAdLoaderDelegate {
    static let recipeEdit = NativeAdStore(adUnitID: AdUnit.recipeEditNative)
    static let timerReady = NativeAdStore(adUnitID: AdUnit.timerReadyNative)

    private(set) var loadedAd: NativeAd?
    @ObservationIgnored private let adUnitID: String
    @ObservationIgnored private var loader: AdLoader?

    private init(adUnitID: String) {
        self.adUnitID = adUnitID
    }

    func load() {
        guard loader == nil, AdConsent.shared.canShowAds else { return }
        let loader = AdLoader(
            adUnitID: adUnitID,
            rootViewController: nil,
            adTypes: [.native],
            options: nil
        )
        loader.delegate = self
        loader.load(Request())
        self.loader = loader
    }

    func adLoader(_ adLoader: AdLoader, didReceive nativeAd: NativeAd) {
        loadedAd = nativeAd
    }

    func adLoader(_ adLoader: AdLoader, didFailToReceiveAdWithError error: any Error) {}
}

/// 아이콘, 제목, 한 줄 설명, 버튼만 보여주는 작은 광고 카드
struct NativeAdCard: UIViewRepresentable {
    static let height: CGFloat = 64
    let nativeAd: NativeAd

    func makeUIView(context: Context) -> NativeAdCardView { NativeAdCardView() }

    func updateUIView(_ view: NativeAdCardView, context: Context) { view.show(nativeAd) }
}

final class NativeAdCardView: NativeAdView {
    private static let ink = UIColor(named: "strongCoffee") ?? .label
    private let icon = UIImageView()
    private let headline = UILabel()
    private let body = UILabel()
    private let callToAction = UIButton(configuration: .filled())

    private static func rounded(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
        let font = UIFont.systemFont(ofSize: size, weight: weight)
        guard let descriptor = font.fontDescriptor.withDesign(.rounded) else { return font }
        return UIFont(descriptor: descriptor, size: size)
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white
        layer.cornerRadius = 20
        layer.cornerCurve = .continuous

        icon.contentMode = .scaleAspectFill
        icon.layer.cornerRadius = 10
        icon.layer.cornerCurve = .continuous
        icon.clipsToBounds = true
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 40),
            icon.heightAnchor.constraint(equalToConstant: 40)
        ])

        headline.font = Self.rounded(14, .semibold)
        headline.textColor = Self.ink
        body.font = Self.rounded(12, .regular)
        body.textColor = Self.ink.withAlphaComponent(0.6)

        // 광고임을 알리는 표시는 AdMob 정책상 꼭 보여야 한다
        let badge = UILabel()
        badge.text = "광고"
        badge.font = Self.rounded(10, .bold)
        badge.textColor = Self.ink.withAlphaComponent(0.7)
        badge.setContentHuggingPriority(.required, for: .horizontal)
        badge.setContentCompressionResistancePriority(.required, for: .horizontal)

        var button = UIButton.Configuration.filled()
        button.cornerStyle = .capsule
        button.baseBackgroundColor = Self.ink
        button.baseForegroundColor = .white
        button.contentInsets = .init(top: 6, leading: 12, bottom: 6, trailing: 12)
        callToAction.configuration = button
        // 버튼 탭은 SDK가 NativeAdView에서 직접 받아 처리한다
        callToAction.isUserInteractionEnabled = false
        callToAction.setContentHuggingPriority(.required, for: .horizontal)
        callToAction.setContentCompressionResistancePriority(.required, for: .horizontal)

        let detail = UIStackView(arrangedSubviews: [badge, body])
        detail.spacing = 4
        let texts = UIStackView(arrangedSubviews: [headline, detail])
        texts.axis = .vertical
        texts.spacing = 2
        let row = UIStackView(arrangedSubviews: [icon, texts, callToAction])
        row.alignment = .center
        row.spacing = 10
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            row.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])

        iconView = icon
        headlineView = headline
        bodyView = body
        callToActionView = callToAction
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show(_ newAd: NativeAd) {
        guard nativeAd !== newAd else { return }
        icon.image = newAd.icon?.image
        icon.isHidden = newAd.icon == nil
        headline.text = newAd.headline
        body.text = newAd.body ?? newAd.advertiser
        callToAction.configuration?.attributedTitle = newAd.callToAction.map {
            AttributedString($0, attributes: .init([.font: Self.rounded(12, .semibold)]))
        }
        callToAction.isHidden = newAd.callToAction == nil
        // 광고를 눌렀을 때 SDK가 띄우는 화면의 기준 뷰 컨트롤러
        newAd.rootViewController = window?.rootViewController
            ?? UIApplication.shared.connectedScenes
                .compactMap { ($0 as? UIWindowScene)?.keyWindow }
                .first?.rootViewController
        // 에셋을 다 채운 뒤에 넣어야 SDK가 노출과 클릭을 제대로 기록한다
        nativeAd = newAd
    }
}
