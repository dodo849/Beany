//
//  NativeAdMediaCard.swift
//  Beany
//
//  Created by DOYEON LEE on 12/2/26.
//

import SwiftUI
import GoogleMobileAds

/// 레시피 카드와 같은 모양으로 목록에 끼워 넣는 광고 카드. 광고 이미지(또는 영상)를 16:9로 보여준다.
struct NativeAdMediaCard: UIViewRepresentable {
    let nativeAd: NativeAd

    static func height(forWidth width: CGFloat) -> CGFloat {
        let inset = NativeAdMediaCardView.inset
        let rowHeight = NativeAdMediaCardView.rowHeight
        let spacing = NativeAdMediaCardView.spacing
        let mediaHeight = (width - inset * 2) * 9 / 16
        return inset + rowHeight + spacing + mediaHeight + spacing + rowHeight + inset
    }

    func makeUIView(context: Context) -> NativeAdMediaCardView { NativeAdMediaCardView() }

    func updateUIView(_ view: NativeAdMediaCardView, context: Context) { view.show(nativeAd) }
}

final class NativeAdMediaCardView: NativeAdView {
    static let inset: CGFloat = 16
    static let rowHeight: CGFloat = 32
    static let spacing: CGFloat = 12

    private static let ink = UIColor(named: "strongCoffee") ?? .label
    private let icon = UIImageView()
    private let headline = UILabel()
    private let media = MediaView()
    private let body = UILabel()
    private let callToAction = UIButton(configuration: .filled())

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white
        layer.cornerRadius = 20
        layer.cornerCurve = .continuous
        clipsToBounds = true

        icon.contentMode = .scaleAspectFill
        icon.layer.cornerRadius = 8
        icon.layer.cornerCurve = .continuous
        icon.clipsToBounds = true

        headline.font = NativeAdCardView.rounded(15, .semibold)
        headline.textColor = Self.ink

        // 광고임을 알리는 표시는 AdMob 정책상 꼭 보여야 한다
        let badge = PaddedLabel()
        badge.text = "광고"
        badge.font = NativeAdCardView.rounded(11, .bold)
        badge.textColor = Self.ink.withAlphaComponent(0.7)
        badge.backgroundColor = (UIColor(named: "coffee") ?? .brown).withAlphaComponent(0.12)
        badge.layer.cornerRadius = 9
        badge.clipsToBounds = true
        badge.setContentHuggingPriority(.required, for: .horizontal)

        media.layer.cornerRadius = 12
        media.layer.cornerCurve = .continuous
        media.clipsToBounds = true
        media.contentMode = .scaleAspectFill

        body.font = NativeAdCardView.rounded(13, .regular)
        body.textColor = Self.ink.withAlphaComponent(0.6)

        var button = UIButton.Configuration.filled()
        button.cornerStyle = .capsule
        button.baseBackgroundColor = Self.ink
        button.baseForegroundColor = .white
        button.contentInsets = .init(top: 6, leading: 14, bottom: 6, trailing: 14)
        callToAction.configuration = button
        // 버튼 탭은 SDK가 NativeAdView에서 직접 받아 처리한다
        callToAction.isUserInteractionEnabled = false
        callToAction.setContentHuggingPriority(.required, for: .horizontal)
        callToAction.setContentCompressionResistancePriority(.required, for: .horizontal)

        layout(badge: badge)

        iconView = icon
        headlineView = headline
        mediaView = media
        bodyView = body
        callToActionView = callToAction
    }

    private func layout(badge: UILabel) {
        let header = UIStackView(arrangedSubviews: [icon, headline, badge])
        header.alignment = .center
        header.spacing = 8
        let footer = UIStackView(arrangedSubviews: [body, callToAction])
        footer.alignment = .center
        footer.spacing = 10

        [header, media, footer].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            addSubview($0)
        }
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: Self.rowHeight),
            icon.heightAnchor.constraint(equalToConstant: Self.rowHeight),
            badge.heightAnchor.constraint(equalToConstant: 18),

            header.topAnchor.constraint(equalTo: topAnchor, constant: Self.inset),
            header.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Self.inset),
            header.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -Self.inset),
            header.heightAnchor.constraint(equalToConstant: Self.rowHeight),

            media.topAnchor.constraint(equalTo: header.bottomAnchor, constant: Self.spacing),
            media.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Self.inset),
            media.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Self.inset),
            media.heightAnchor.constraint(equalTo: media.widthAnchor, multiplier: 9.0 / 16.0),

            footer.topAnchor.constraint(equalTo: media.bottomAnchor, constant: Self.spacing),
            footer.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Self.inset),
            footer.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Self.inset),
            footer.heightAnchor.constraint(equalToConstant: Self.rowHeight)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show(_ newAd: NativeAd) {
        guard nativeAd !== newAd else { return }
        icon.image = newAd.icon?.image
        icon.isHidden = newAd.icon == nil
        headline.text = newAd.headline
        media.mediaContent = newAd.mediaContent
        body.text = newAd.body ?? newAd.advertiser
        callToAction.configuration?.attributedTitle = newAd.callToAction.map {
            AttributedString($0, attributes: .init([.font: NativeAdCardView.rounded(13, .semibold)]))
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

/// 좌우 여백이 있는 "광고" 뱃지용 라벨
private final class PaddedLabel: UILabel {
    private let padding = UIEdgeInsets(top: 0, left: 7, bottom: 0, right: 7)

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: padding))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + padding.left + padding.right, height: size.height)
    }
}
