//
//  RecipeInputModel+Validation.swift
//  Beany
//
//  Created by DOYEON LEE on 12/1/26.
//

import Foundation

extension RecipeAddView.RecipeInputModel {
    enum Limit {
        static let seconds = 1...600
        static let water = 1...1000
        static let maxStepCount = 10
        static let maxNameLength = 30
    }

    /// 저장할 수 없으면 사용자에게 보여줄 메시지를, 저장할 수 있으면 nil을 반환한다.
    func validationMessage() -> String? {
        for (index, step) in steps.enumerated() {
            let stepNumber = index + 1
            guard let seconds = Int(step.seconds) else {
                return "\(stepNumber)단계의 시간을 입력해주세요"
            }
            guard let water = Int(step.water) else {
                return "\(stepNumber)단계의 물 양을 입력해주세요"
            }
            if !Limit.seconds.contains(seconds) {
                return "\(stepNumber)단계의 시간은 "
                    + "\(Limit.seconds.lowerBound)~\(Limit.seconds.upperBound)초로 입력해주세요"
            }
            if !Limit.water.contains(water) {
                return "\(stepNumber)단계의 물 양은 "
                    + "\(Limit.water.lowerBound)~\(Limit.water.upperBound)ml로 입력해주세요"
            }
        }
        return nil
    }
}
