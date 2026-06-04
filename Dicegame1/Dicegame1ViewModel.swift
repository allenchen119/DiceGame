import Foundation
import SwiftUI
import Combine
#if canImport(UIKit)
import UIKit
#endif

// 定義篩選條件 Enum
enum Criteria {
    case big
    case small
    case red
    case black
    case odd
    case even
}

// 定義遊戲模式 Enum
enum GameMode {
    case liarsDice
    case bigSmall
    case redBlack
    case oddEven
    case pokerDice
}

// 定義 Dice 模型
struct Dice: Identifiable {
    let id: UUID
    var value: Int
    var isLocked: Bool
    var isRemoved: Bool // 新增：標記為已移除
    
    init(id: UUID = UUID(), value: Int = Int.random(in: 1...6), isLocked: Bool = false, isRemoved: Bool = false) {
        self.id = id
        self.value = value
        self.isLocked = isLocked
        self.isRemoved = isRemoved
    }
}

// 建立 DiceGameViewModel
class DiceGameViewModel: ObservableObject {
    @Published var dices: [Dice] = (0..<5).map { _ in Dice() }
    @Published var gameMode: GameMode = .bigSmall
    @Published var isDiceHidden: Bool = true // 新增：預設吹牛模式遮罩開啟
    @Published var isRolling: Bool = false // 新增：搖骰子動畫狀態
    
    // 預設 5 顆骰子
    init(gameMode: GameMode = .bigSmall) {
        self.gameMode = gameMode
    }
    
    // 實作 rollDice
    func rollDice() {
        guard !isRolling else { return }
        isRolling = true
        
        Task { @MainActor in
            let rollTimes = Int.random(in: 7...10) // 稍微增加次數，讓聲音更紮實
            let intervalSeconds = 0.5 / Double(rollTimes)
            
            for _ in 0..<rollTimes {
                // 每跳一次點數，就播一聲「噠」
                SoundManager.shared.playSingleTick()
                
                for i in dices.indices {
                    if !dices[i].isLocked && !dices[i].isRemoved {
                        dices[i].value = Int.random(in: 1...6)
                    }
                }
                
                try? await Task.sleep(for: .seconds(intervalSeconds))
            }
            
            isRolling = false
            
            // 結束時給一個稍微重一點的落定感
            let finalImpact = UIImpactFeedbackGenerator(style: .medium)
            finalImpact.impactOccurred()
        }
    }
    
    // 新增：重置遊戲
    func resetGame() {
        for i in dices.indices {
            dices[i].isRemoved = false
            dices[i].isLocked = false
        }
        
        // 每局開始都是蓋著的
        isDiceHidden = true
        
        rollDice()
    }
    
    // 修正後的篩選邏輯函數
    func removeMatchingDice(criteria: Criteria) {
        // 先決定有哪些即將被拿掉的骰子
        var matchedIndices: [Int] = []
        for i in dices.indices {
            let val = dices[i].value
            var isMatch = false
            
            switch criteria {
            case .big:
                isMatch = (val >= 4 && val <= 6)
            case .small:
                isMatch = (val >= 1 && val <= 3)
            case .red:
                isMatch = (val == 1 || val == 4)
            case .black:
                isMatch = (val == 2 || val == 3 || val == 5 || val == 6)
            case .odd:
                isMatch = (val % 2 != 0)
            case .even:
                isMatch = (val % 2 == 0)
            }
            
            if isMatch && !dices[i].isRemoved {
                matchedIndices.append(i)
            }
        }
        
        guard !matchedIndices.isEmpty else { return }
        
        Task { @MainActor in
            // 1. 如果處於蓋著的盲玩狀態，先「開盅」讓玩家預覽
            if isDiceHidden {
                withAnimation(.spring(response: 0.4, dampingFraction:0.7)) {
                    isDiceHidden = false
                }
                // 暫停 1.5 秒讓玩家看清楚點數 (依據你代碼中的設定)
                try? await Task.sleep(for: .seconds(1.5))
            }
            
            // 2. 執行平滑移除過場動畫
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                for i in matchedIndices {
                    dices[i].isRemoved = true
                }
            }
            
            // --- 💡 這裡就是你要貼的位置 ---
            // 3. 檢查是否所有骰子都被拿光了
            // 我們延遲一下，等移除動畫跑完再觸發震動
            try? await Task.sleep(for: .seconds(0.5))
            
            if dices.allSatisfy({ $0.isRemoved }) {
                // 調用 SoundManager 裡的失敗震動
                SoundManager.shared.playGameOverVibration()
            }
        }
    }
    

}
