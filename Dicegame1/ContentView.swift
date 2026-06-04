import SwiftUI



// 擴展 GameMode 加入 Picker 選單支援

extension GameMode: CaseIterable, Identifiable {

    public static var allCases: [GameMode] {

        return [.liarsDice, .bigSmall, .redBlack, .oddEven, .pokerDice]

    }

    public var id: Self { self }

    

    var title: String {

        switch self {

        case .liarsDice: return "吹牛"

        case .bigSmall: return "大小"

        case .redBlack: return "紅黑"

        case .oddEven: return "奇偶"

        case .pokerDice: return "兔呸"

        }

    }

}



struct ContentView: View {

    @StateObject private var viewModel = DiceGameViewModel()

    

    var body: some View {

        ZStack {

            // 背景設計 (深色精緻質感)

            LinearGradient(colors: [Color(red: 0.1, green: 0.15, blue: 0.25), Color(red: 0.05, green: 0.1, blue: 0.15)], startPoint: .topLeading, endPoint: .bottomTrailing)

                .ignoresSafeArea()

            

            VStack(spacing: 25) {

                

                // 1. 頂部導航與右上角重置按鈕
                HStack(spacing: 12) {
                    Picker("遊戲模式", selection: $viewModel.gameMode.animation(.spring())) {
                        ForEach(GameMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    // 縮小的圓形重置按鈕
                    Button(action: {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                            viewModel.resetGame()
                        }
                    }) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.white.opacity(0.15))
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.3), radius: 3, x: 0, y: 2)
                    }
                }
                .padding()
                
                // 全局遮盅開關 (橫寬版按鈕)
                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                        viewModel.isDiceHidden.toggle()
                    }
                }) {
                    HStack {
                        Image(systemName: viewModel.isDiceHidden ? "eye.slash.fill" : "eye.fill")
                        Text(viewModel.isDiceHidden ? "已蓋盅 (盲玩中)" : "已開盅")
                            .font(.headline)
                            .fontWeight(.bold)
                    }
                    .foregroundColor(.white)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
                    .background(viewModel.isDiceHidden ? Color.gray.opacity(0.8) : Color(red: 0.2, green: 0.5, blue: 0.8))
                    .cornerRadius(15)
                    .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 3)
                }
                .padding(.horizontal, 20)
                
                Spacer()

                

                // 2. 骰子容器 (兩排佈局：上2下3)

                VStack(spacing: 12) {

                    // 第一排 (前兩顆)

                    HStack(spacing: 12) {

                        ForEach(viewModel.dices.filter { !$0.isRemoved }.prefix(2)) { dice in

                            renderedDice(for: dice)

                        }

                    }

                    

                    // 第二排 (剩下的最多三顆)

                    if viewModel.dices.filter({ !$0.isRemoved }).count > 2 {

                        HStack(spacing: 12) {

                            ForEach(viewModel.dices.filter { !$0.isRemoved }.dropFirst(2)) { dice in

                                renderedDice(for: dice)

                            }

                        }

                    }

                }

                .padding(.vertical, 30)

                .padding(.horizontal, 15)

                // 吹牛模式遮罩層 (Overlay)

                .overlay(

                    Group {
                        if viewModel.isDiceHidden {
                            RoundedRectangle(cornerRadius: 30)

                                .fill(Color(white: 0.15)) // 完全不透明的深灰色實心方塊

                                .overlay(

                                    VStack(spacing: 12) {

                                        Image(systemName: "eye.slash.fill")

                                            .font(.system(size: 50))

                                        Text("骰子已隱藏")

                                            .font(.title3.bold())

                                    }

                                    .foregroundColor(.white)

                                )

                                .shadow(color: .black.opacity(0.8), radius: 15, x: 0, y: 10)

                                .transition(.opacity) // 遮罩的淡入淡出

                        }

                    }

                )

                

                Spacer()

                

                // 3. 條件控制項

                VStack(spacing: 20) {

                    if viewModel.gameMode == .liarsDice {
                        Text("吹牛模式：請搖骰後再自行開盅！")
                            .font(.headline)
                            .foregroundColor(.gray)
                            
                    } else {

                        // 拿掉系列控制（包含第三個功能：重置所有的拿掉狀態）

                        removalButtons(for: viewModel.gameMode)

                    }

                }

                .frame(height: 80) // 固定高度避免佈局跳動

                

                // 4. 動態與擲骰按鈕
                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                        viewModel.rollDice()
                    }
                }) {
                    HStack {
                        Image(systemName: "dice.fill")
                            .font(.title)
                        Text("擲骰子")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .background(
                        LinearGradient(colors: [Color.indigo, Color.purple], startPoint: .leading, endPoint: .trailing)
                    )
                    .cornerRadius(15)
                    .shadow(color: .purple.opacity(0.5), radius: 10, x: 0, y: 5)
                }
                .padding(.horizontal, 30)
                .padding(.bottom, 40)

            }

        }

        .preferredColorScheme(.dark)

    }

    

    // 單一骰子的互動與動畫封裝

    @ViewBuilder

    func renderedDice(for dice: Dice) -> some View {

        DiceView(dice: dice, isRolling: viewModel.isRolling)

            .onTapGesture {

                // 點擊鎖定/解鎖

                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {

                    if let index = viewModel.dices.firstIndex(where: { $0.id == dice.id }) {

                        viewModel.dices[index].isLocked.toggle()

                    }

                }

            }

            // 骰子出現與消失的 Spring 動畫

            .transition(.asymmetric(insertion: .scale.combined(with: .opacity), removal: .scale.combined(with: .opacity)))

    }

    

    // 動態依模式切換的篩選按鈕列

    @ViewBuilder

    func removalButtons(for mode: GameMode) -> some View {

        HStack(spacing: 15) {

            if mode == .bigSmall {

                actionButton(title: "拿掉大", icon: "arrow.up.circle.fill", color: .red) { viewModel.removeMatchingDice(criteria: .big) }

                actionButton(title: "拿掉小", icon: "arrow.down.circle.fill", color: .blue) { viewModel.removeMatchingDice(criteria: .small) }

            } else if mode == .redBlack {

                actionButton(title: "拿掉紅", icon: "paintbrush.fill", color: .red) { viewModel.removeMatchingDice(criteria: .red) }

                actionButton(title: "拿掉黑", icon: "paintbrush.fill", color: .black) { viewModel.removeMatchingDice(criteria: .black) }

            } else if mode == .oddEven {

                actionButton(title: "拿掉奇", icon: "1.circle.fill", color: .orange) { viewModel.removeMatchingDice(criteria: .odd) }

                actionButton(title: "拿掉偶", icon: "2.circle.fill", color: .indigo) { viewModel.removeMatchingDice(criteria: .even) }

            }

        }

    }

    

    // 高質感的篩選控制按鈕模組

    @ViewBuilder

    func actionButton(title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {

        Button(action: {

            withAnimation(.spring()) {

                action()

            }

        }) {

            VStack(spacing: 5) {

                Image(systemName: icon)

                    .font(.title2)

                Text(title)

                    .font(.caption)

                    .fontWeight(.bold)

            }

            .foregroundColor(.white)

            .padding(.vertical, 12)

            .padding(.horizontal, 15)

            .background(color.opacity(0.8))

            .cornerRadius(12)

            .shadow(radius: 3)

        }

    }

}



// 呈現單一骰子視圖

struct DiceView: View {

    let dice: Dice

    let isRolling: Bool

    

    var body: some View {

        ZStack(alignment: .topTrailing) {

            ZStack {

                // 背景板: 真實感純白正方形底座與清晰黑色外框

                RoundedRectangle(cornerRadius: 15)

                    .fill(dice.isLocked ? Color.gray.opacity(0.5) : Color.white)

                    .overlay(

                        RoundedRectangle(cornerRadius: 15)

                            .stroke(Color.black, lineWidth: 3) // 硬編碼的純黑色外框

                    )

                    .shadow(color: .black.opacity(0.2), radius: 4, x: 2, y: 2)

                    .aspectRatio(1.0, contentMode: .fit)

                    // 👉 將動畫效果（旋轉、位移、縮放）套用在骰子的底色容器（背景層）上

                    .rotationEffect(.degrees(isRolling && !dice.isLocked ? Double.random(in: -10...10) : 0))

                    .offset(

                        x: isRolling && !dice.isLocked ? CGFloat.random(in: -5...5) : 0,

                        y: isRolling && !dice.isLocked ? CGFloat.random(in: -5...5) : 0

                    )

                    // 👉 利用彈性動畫使其位置更新時平滑跳動

                    .animation(.interpolatingSpring(stiffness: 300, damping: 10), value: dice.value)

                

                // 骰子點數圖案: 不使用 .fill 版本，疊加在手動繪製的邊框內

                Image(systemName: "die.face.\(dice.value)")

                    .resizable()

                    .aspectRatio(contentMode: .fit)

                    .foregroundColor((dice.value == 1 || dice.value == 4) ? .red : .black) // 僅作用於 Image

                    .padding(12) // 確保點數不會碰到黑色外框

                    // 確保點數切換沒有漸變動畫殘影

                    .animation(nil, value: dice.value)

            }

            

            // 鎖定圖標提示 (位於右上方)

            if dice.isLocked {

                Image(systemName: "lock.fill")

                    .foregroundColor(.white)

                    .font(.subheadline)

                    .padding(6)

                    .background(Circle().fill(Color.red.opacity(0.9)))

                    .offset(x: 5, y: -5)

                    .transition(.scale)

            }

        }

        // 利用 maxWidth 結合佈局平分，極限縮放至 115

        .frame(minWidth: 90, maxWidth: 115)

        .aspectRatio(1.0, contentMode: .fit)

    }

}



#Preview {

    ContentView()

}
