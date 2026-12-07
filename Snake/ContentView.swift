import SwiftUI

struct ContentView: View {
    @StateObject private var game = GameModel()

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width - 32, geo.size.height * 0.62)
            let cell = side / CGFloat(game.columns)

            VStack(spacing: 16) {
                header
                board(cell: cell)
                controls
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                LinearGradient(
                    colors: [Color(hex: 0x0F2027), Color(hex: 0x203A43), Color(hex: 0x2C5364)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
        }
    }

    // MARK: 顶部分数栏
    private var header: some View {
        HStack(spacing: 24) {
            StatView(title: "得分", value: "\(game.score)", color: .yellow)
            StatView(title: "最高", value: "\(game.best)", color: .orange)
        }
        .padding(.top, 12)
    }

    // MARK: 棋盘
    private func board(cell: CGFloat) -> some View {
        ZStack {
            // 棋盘背景
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.black.opacity(0.28))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )

            // 网格点
            GridPattern(columns: game.columns, rows: game.rows)
                .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
                .padding(4)

            // 食物
            let foodRect = rect(for: game.food, cell: cell)
            ZStack {
                Circle()
                    .fill(Color.red)
                    .frame(width: cell * 0.72, height: cell * 0.72)
                    .shadow(color: .red.opacity(0.8), radius: 6)
                Circle()
                    .fill(Color.white.opacity(0.5))
                    .frame(width: cell * 0.18, height: cell * 0.18)
                    .offset(x: -cell * 0.16, y: -cell * 0.16)
            }
            .position(x: foodRect.midX, y: foodRect.midY)

            // 蛇
            ForEach(Array(game.snake.enumerated()), id: \.offset) { index, cellItem in
                let r = rect(for: cellItem, cell: cell)
                let isHead = index == 0
                RoundedRectangle(cornerRadius: cell * 0.22)
                    .fill(isHead ? Color.green : Color.green.opacity(0.75))
                    .overlay(
                        RoundedRectangle(cornerRadius: cell * 0.22)
                            .stroke(Color.white.opacity(isHead ? 0.5 : 0.15), lineWidth: 1)
                    )
                    .frame(width: cell * 0.88, height: cell * 0.88)
                    .position(x: r.midX, y: r.midY)
            }

            // 状态遮罩
            overlayView
        }
        .frame(width: cell * CGFloat(game.columns), height: cell * CGFloat(game.rows))
        .gesture(
            DragGesture(minimumDistance: 20)
                .onEnded { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    if abs(dx) > abs(dy) {
                        game.turn(dx > 0 ? .right : .left)
                    } else {
                        game.turn(dy > 0 ? .down : .up)
                    }
                }
        )
        .onTapGesture {
            switch game.state {
            case .ready, .gameOver:
                game.start()
            case .playing, .paused:
                game.togglePause()
            }
        }
    }

    // MARK: 状态遮罩
    @ViewBuilder
    private var overlayView: some View {
        switch game.state {
        case .ready:
            OverlayCard(title: "贪吃蛇", subtitle: "点击开始 · 滑动控制方向")
        case .paused:
            OverlayCard(title: "已暂停", subtitle: "点击继续")
        case .gameOver:
            OverlayCard(title: "游戏结束", subtitle: "得分 \(game.score) · 点击再来一局")
        case .playing:
            EmptyView()
        }
    }

    // MARK: 控件区
    private var controls: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    game.turn(.left)
                } label: {
                    Image(systemName: "arrow.left")
                }
                Spacer()
                Button {
                    game.turn(.up)
                } label: {
                    Image(systemName: "arrow.up")
                }
                Spacer()
                Button {
                    game.turn(.down)
                } label: {
                    Image(systemName: "arrow.down")
                }
                Spacer()
                Button {
                    game.turn(.right)
                } label: {
                    Image(systemName: "arrow.right")
                }
            }
            Button {
                game.reset()
            } label: {
                Text("重新开始").font(.subheadline.weight(.semibold))
            }
        }
        .buttonStyle(DirectionButtonStyle())
        .padding(.horizontal, 32)
        .padding(.bottom, 20)
    }

    /// 把格子坐标换算成棋盘内的像素矩形
    private func rect(for c: Cell, cell: CGFloat) -> CGRect {
        CGRect(
            x: CGFloat(c.x) * cell + cell / 2,
            y: CGFloat(c.y) * cell + cell / 2,
            width: cell,
            height: cell
        )
    }
}

// MARK: - 统计卡片
private struct StatView: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(title).font(.caption).foregroundColor(.white.opacity(0.7))
            Text(value).font(.title2.bold()).foregroundColor(color)
        }
        .frame(minWidth: 70)
        .padding(.vertical, 6)
        .padding(.horizontal, 14)
        .background(Color.black.opacity(0.25))
        .cornerRadius(10)
    }
}

// MARK: - 状态卡片
private struct OverlayCard: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 8) {
            Text(title).font(.title.bold()).foregroundColor(.white)
            Text(subtitle).font(.subheadline).foregroundColor(.white.opacity(0.8))
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
        .background(Color.black.opacity(0.7))
        .cornerRadius(16)
    }
}

// MARK: - 方向按钮样式
private struct DirectionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.semibold))
            .foregroundColor(.white)
            .frame(width: 52, height: 44)
            .background(Color.white.opacity(configuration.isPressed ? 0.3 : 0.15))
            .cornerRadius(12)
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
    }
}

// MARK: - 网格线
private struct GridPattern: Shape {
    let columns: Int
    let rows: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width / CGFloat(columns)
        let h = rect.height / CGFloat(rows)
        for i in 0...columns {
            let x = rect.minX + CGFloat(i) * w
            path.move(to: CGPoint(x: x, y: rect.minY))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
        }
        for j in 0...rows {
            let y = rect.minY + CGFloat(j) * h
            path.move(to: CGPoint(x: rect.minX, y: y))
            path.addLine(to: CGPoint(x: rect.maxX, y: y))
        }
        return path
    }
}

// MARK: - 十六进制颜色
extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
