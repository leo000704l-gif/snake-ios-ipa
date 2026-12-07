
import SwiftUI
import Combine

// MARK: - 方向
enum Direction {
    case up, down, left, right

    var delta: (Int, Int) {
        switch self {
        case .up:    return (0, -1)
        case .down:  return (0,  1)
        case .left:  return (-1, 0)
        case .right: return ( 1, 0)
        }
    }

    /// 是否与原方向相反（蛇不能 180° 掉头）
    func isOpposite(_ other: Direction) -> Bool {
        switch (self, other) {
        case (.up, .down), (.down, .up), (.left, .right), (.right, .left):
            return true
        default:
            return false
        }
    }
}

// MARK: - 游戏状态
enum GameState {
    case ready       // 等待开始
    case playing
    case paused
    case gameOver
}

// MARK: - 格子坐标
struct Cell: Hashable {
    var x: Int
    var y: Int
}

// MARK: - 游戏核心逻辑
final class GameModel: ObservableObject {

    // 棋盘尺寸
    let columns = 20
    let rows = 24

    // 对外发布的状态
    @Published var snake: [Cell] = []
    @Published var food: Cell = Cell(x: 0, y: 0)
    @Published var score: Int = 0
    @Published var best: Int = 0
    @Published var state: GameState = .ready

    // 内部状态
    private var direction: Direction = .right
    private var nextDirection: Direction = .right
    private var timer: Timer?
    private var tickInterval: TimeInterval = 0.16

    private let bestKey = "snake.best.score"

    init() {
        best = UserDefaults.standard.integer(forKey: bestKey)
        reset()
    }

    deinit {
        stopTimer()
    }

    // MARK: 重置
    func reset() {
        stopTimer()
        let cx = columns / 2
        let cy = rows / 2
        // 初始蛇：头在右，身体向左排 3 节
        snake = [Cell(x: cx, y: cy), Cell(x: cx - 1, y: cy), Cell(x: cx - 2, y: cy)]
        direction = .right
        nextDirection = .right
        score = 0
        tickInterval = 0.16
        state = .ready
        spawnFood()
    }

    // MARK: 开始 / 暂停 / 继续
    func start() {
        guard state == .ready || state == .gameOver else { return }
        if state == .gameOver { reset() }
        state = .playing
        startTimer()
    }

    func togglePause() {
        switch state {
        case .playing:
            state = .paused
            stopTimer()
        case .paused:
            state = .playing
            startTimer()
        default:
            break
        }
    }

    // MARK: 转向（带缓冲，避免一帧内连续转向导致自咬）
    func turn(_ newDirection: Direction) {
        guard state == .playing else { return }
        // 只能相对“当前已生效方向”转向，且一帧内只接受一次
        guard !newDirection.isOpposite(direction) else { return }
        guard nextDirection == direction else { return }
        nextDirection = newDirection
    }

    // MARK: 定时器
    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: tickInterval, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: 每一步
    private func tick() {
        guard state == .playing else { return }

        direction = nextDirection
        let (dx, dy) = direction.delta
        let head = snake[0]
        let newHead = Cell(x: head.x + dx, y: head.y + dy)

        // 撞墙
        if newHead.x < 0 || newHead.x >= columns || newHead.y < 0 || newHead.y >= rows {
            gameOver()
            return
        }

        // 咬到自己（尾巴那一格在移动时会腾空，可以进入）
        let bodyToCheck = (newHead == food) ? snake : Array(snake.dropLast())
        if bodyToCheck.contains(newHead) {
            gameOver()
            return
        }

        snake.insert(newHead, at: 0)

        if newHead == food {
            score += 1
            if score > best {
                best = score
                UserDefaults.standard.set(best, forKey: bestKey)
            }
            // 每吃 5 个加速一点，最快 0.08s
            if score % 5 == 0 {
                tickInterval = max(0.08, tickInterval - 0.012)
                startTimer()
            }
            spawnFood()
        } else {
            snake.removeLast()
        }
    }

    // MARK: 生成食物（避开蛇身）
    private func spawnFood() {
        var empty: [Cell] = []
        for y in 0..<rows {
            for x in 0..<columns {
                let cell = Cell(x: x, y: y)
                if !snake.contains(cell) {
                    empty.append(cell)
                }
            }
        }
        food = empty.randomElement() ?? Cell(x: 0, y: 0)
    }

    private func gameOver() {
        stopTimer()
        state = .gameOver
    }
}
