//
//  TimerStepListView.swift
//  Beany
//
//  Created by DOYEON LEE on 12/1/26.
//

import SwiftUI

struct TimerStepListView: View {
    let steps: [Step]
    let primary: Color

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                HStack(spacing: 12) {
                    Text("\(index + 1)")
                        .font(.rounded(13, .bold))
                        .frame(width: 22, height: 22)
                        .background(primary.opacity(0.1), in: Circle())
                    Text(step.name.isEmpty ? "\(index + 1)단계" : step.name)
                        .font(.rounded(15, .medium))
                    Spacer()
                    Text("\(step.water)ml · \(TimeFormatHelper.secondsToTimeString(step.seconds))")
                        .font(.rounded(15))
                        .monospacedDigit()
                        .opacity(0.7)
                }
                .padding(.vertical, 10)
                if index != steps.count - 1 {
                    Divider().overlay(primary.opacity(0.1))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .background(primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    TimerStepListView(steps: sampleSteps, primary: .strongCoffee)
        .padding()
}
