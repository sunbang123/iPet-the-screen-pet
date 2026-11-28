import SwiftUI
import UIKit

enum ParrotPixelArt {
    enum PixelColor: Character {
        case black = "#"
        case red = "r"
        case darkRed = "d"
        case orange = "o"
        case yellow = "y"
        case white = "w"
        case blue = "b"
        case cyan = "c"
        case brown = "t"
        case gray = "g"

        var uiColor: UIColor {
            switch self {
            case .black: UIColor(red: 0.03, green: 0.03, blue: 0.04, alpha: 1)
            case .red: UIColor(red: 0.82, green: 0.06, blue: 0.09, alpha: 1)
            case .darkRed: UIColor(red: 0.61, green: 0.03, blue: 0.06, alpha: 1)
            case .orange: UIColor(red: 0.98, green: 0.32, blue: 0.08, alpha: 1)
            case .yellow: UIColor(red: 1.00, green: 0.79, blue: 0.03, alpha: 1)
            case .white: UIColor(white: 0.98, alpha: 1)
            case .blue: UIColor(red: 0.02, green: 0.43, blue: 0.75, alpha: 1)
            case .cyan: UIColor(red: 0.00, green: 0.64, blue: 0.91, alpha: 1)
            case .brown: UIColor(red: 0.64, green: 0.31, blue: 0.12, alpha: 1)
            case .gray: UIColor(red: 0.38, green: 0.33, blue: 0.32, alpha: 1)
            }
        }

        var color: Color {
            Color(uiColor: uiColor)
        }
    }

    struct Pixel {
        let column: Int
        let row: Int
        let color: PixelColor
    }

    static let rows = [
        ".......#####........",
        "......#ooooo##.......",
        ".....#oo##wwr#.......",
        "....####.#wwrr#......",
        "...#yyyy##wwrr#......",
        "..#yyyyyyy#rrr#......",
        "..#yyyyyy##rrr#......",
        "..#yyyy###rrrrr#.....",
        "...####rrrrrrrrr#....",
        ".....#rrrororrrr#....",
        "....#rrrrrrrrrrrr#...",
        "....#rrrrr##rrrrr#...",
        "....#rrrrr##rryyy#...",
        "....#rrrrr##rrycy#...",
        "....#rrrrr##rrbbb#...",
        ".....#drrrr#rrrcb#...",
        ".....#ddrrrrrrrcbb#..",
        "......#ddrrrrrrrbb#..",
        ".......##r##rrrrbb#..",
        ".....###ggg###rrrb#..",
        "....#tttgggttt#rrb#..",
        ".......#t#....#rrb#..",
        ".......#t#....#rrb#..",
        ".......#t#.....###...",
        ".......#t#............"
    ]

    static let columnCount = rows.map(\.count).max() ?? 1
    static let rowCount = rows.count

    static let pixels: [Pixel] = {
        rows.enumerated().flatMap { row, line in
            Array(line).enumerated().compactMap { column, character in
                guard let color = PixelColor(rawValue: character) else { return nil }
                return Pixel(column: column, row: row, color: color)
            }
        }
    }()

    static func draw(in context: CGContext, rect: CGRect, phase: Double) {
        let cellSize = floor(min(
            rect.width / CGFloat(columnCount),
            rect.height / CGFloat(rowCount)
        ))
        guard cellSize >= 1 else { return }

        let artWidth = CGFloat(columnCount) * cellSize
        let artHeight = CGFloat(rowCount) * cellSize
        let bounce = CGFloat(sin(phase * 3.1) * Double(cellSize * 0.35))
        let originX = rect.midX - artWidth / 2
        let originY = rect.midY - artHeight / 2 + bounce

        context.saveGState()
        context.interpolationQuality = .none
        for pixel in pixels {
            let pixelRect = CGRect(
                x: originX + CGFloat(pixel.column) * cellSize,
                y: originY + CGFloat(rowCount - pixel.row - 1) * cellSize,
                width: cellSize,
                height: cellSize
            )
            context.setFillColor(pixel.color.uiColor.cgColor)
            context.fill(pixelRect.integral)
        }
        context.restoreGState()
    }
}

struct ParrotPixelView: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { timeline in
            Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                let cellSize = floor(min(
                    size.width / CGFloat(ParrotPixelArt.columnCount),
                    size.height / CGFloat(ParrotPixelArt.rowCount)
                ))
                guard cellSize >= 1 else { return }

                let artWidth = CGFloat(ParrotPixelArt.columnCount) * cellSize
                let artHeight = CGFloat(ParrotPixelArt.rowCount) * cellSize
                let phase = timeline.date.timeIntervalSinceReferenceDate
                let bounce = CGFloat(sin(phase * 3.1) * Double(cellSize * 0.35))
                let originX = (size.width - artWidth) / 2
                let originY = (size.height - artHeight) / 2 + bounce

                for pixel in ParrotPixelArt.pixels {
                    let rect = CGRect(
                        x: originX + CGFloat(pixel.column) * cellSize,
                        y: originY + CGFloat(pixel.row) * cellSize,
                        width: cellSize,
                        height: cellSize
                    ).integral
                    context.fill(Path(rect), with: .color(pixel.color.color))
                }
            }
        }
        .aspectRatio(
            CGFloat(ParrotPixelArt.columnCount) / CGFloat(ParrotPixelArt.rowCount),
            contentMode: .fit
        )
        .accessibilityLabel("빨간 픽셀 앵무새")
    }
}
