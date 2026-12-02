//
//  SettingView.swift
//  Tokhand
//
//  Created by DOYEON LEE on 5/8/24.
//

import SwiftUI

import StackCoordinator

struct SettingView: View {

    var coordinator = BaseCoordinator<SettingLink>()

    @State private var isSoundOn = true

    private let contactEmail = "do83430208@gmail.com"
    private var appVersion: String {
        return Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $isSoundOn) {
                    Label("소리 및 진동", systemImage: "speaker.wave.2")
                }
                .tint(.coffee)
                .onChange(of: isSoundOn) {
                    UserDefaultsRepository.save(isSoundOn, forKey: .isSoundOn)
                }
            } header: {
                Text("타이머")
            } footer: {
                Text("시작·일시정지, 다음 단계, 추출 완료 시점에 알려드려요.")
            }

            Section("정보") {
                if let mailURL = URL(string: "mailto:\(contactEmail)") {
                    Link(destination: mailURL) {
                        HStack {
                            Label("문의하기", systemImage: "envelope")
                            Spacer()
                            Text(contactEmail)
                                .font(.system(size: 14))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                if AdConsent.shared.needsPrivacyOptions {
                    Button(action: { Task { await AdConsent.shared.presentPrivacyOptions() } }) {
                        Label("광고 개인정보 설정", systemImage: "hand.raised")
                    }
                }
                HStack {
                    Label("버전", systemImage: "info.circle")
                    Spacer()
                    Text(appVersion)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .font(.rounded(16))
        .foregroundStyle(Color.strongCoffee)
        .scrollContentBackground(.hidden)
        .background(Color.cream)
        .navigationTitle("설정")
        .navigationBarTitleDisplayMode(.large)
        .customBackButton {
            coordinator.path.removeLast()
        }
        .onAppear {
            isSoundOn = UserDefaultsRepository.get(forKey: .isSoundOn, false)
        }
    }
}

#Preview {
    SettingView()
}
