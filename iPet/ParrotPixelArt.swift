import SwiftUI
import UIKit

enum ParrotExpression: Equatable {
    case idle
    case happy
    case flapping
    case sleeping
}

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

    struct CloudBlock {
        let column: CGFloat
        let row: CGFloat
        let width: CGFloat
        let height: CGFloat
        let opacity: CGFloat
    }

    static let skyColor = UIColor(red: 0.39, green: 0.76, blue: 0.94, alpha: 1)
    static let cloudBlocks = [
        CloudBlock(column: 1, row: 3, width: 5, height: 1, opacity: 0.94),
        CloudBlock(column: 2, row: 2, width: 3, height: 1, opacity: 0.94),
        CloudBlock(column: 3, row: 1, width: 1, height: 1, opacity: 0.94),
        CloudBlock(column: 14, row: 5, width: 5, height: 1, opacity: 0.88),
        CloudBlock(column: 15, row: 4, width: 3, height: 1, opacity: 0.88),
        CloudBlock(column: 16, row: 3, width: 1, height: 1, opacity: 0.88),
        CloudBlock(column: 0, row: 14, width: 4, height: 1, opacity: 0.72),
        CloudBlock(column: 1, row: 13, width: 2, height: 1, opacity: 0.72),
        CloudBlock(column: 16, row: 16, width: 4, height: 1, opacity: 0.68),
        CloudBlock(column: 17, row: 15, width: 2, height: 1, opacity: 0.68)
    ]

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

    static func drawSky(in context: CGContext, rect: CGRect) {
        context.setFillColor(skyColor.cgColor)
        context.fill(rect)

        let unit = rect.width / 20
        context.setFillColor(UIColor.white.cgColor)
        for block in cloudBlocks {
            context.setAlpha(block.opacity)
            context.fill(CGRect(
                x: rect.minX + block.column * unit,
                y: rect.maxY - (block.row + block.height) * unit,
                width: block.width * unit,
                height: block.height * unit
            ).integral)
        }
        context.setAlpha(1)
    }

    static func draw(
        in context: CGContext,
        rect: CGRect,
        phase: Double,
        expression: ParrotExpression
    ) {
        let cellSize = floor(min(
            rect.width / CGFloat(columnCount),
            rect.height / CGFloat(rowCount)
        ))
        guard cellSize >= 1 else { return }

        let artWidth = CGFloat(columnCount) * cellSize
        let artHeight = CGFloat(rowCount) * cellSize
        let bounce = bounceOffset(phase: phase, cellSize: cellSize, expression: expression)
        let originX = rect.midX - artWidth / 2
        let originY = rect.midY - artHeight / 2 + bounce

        context.saveGState()
        context.interpolationQuality = .none
        for pixel in pixels {
            let wingOffset = wingOffset(
                for: pixel,
                phase: phase,
                cellSize: cellSize,
                expression: expression
            )
            fill(
                pixel: pixel,
                in: context,
                originX: originX + wingOffset,
                originY: originY,
                cellSize: cellSize,
                flippedVertically: true
            )
        }
        for pixel in facePixels(for: expression) {
            fill(
                pixel: pixel,
                in: context,
                originX: originX,
                originY: originY,
                cellSize: cellSize,
                flippedVertically: true
            )
        }
        context.restoreGState()
    }

    static func facePixels(for expression: ParrotExpression) -> [Pixel] {
        switch expression {
        case .idle:
            [Pixel(column: 10, row: 2, color: .black)]
        case .happy, .flapping:
            [
                Pixel(column: 8, row: 2, color: .white),
                Pixel(column: 8, row: 3, color: .white),
                Pixel(column: 9, row: 2, color: .white),
                Pixel(column: 10, row: 3, color: .black),
                Pixel(column: 11, row: 4, color: .black)
            ]
        case .sleeping:
            [
                Pixel(column: 8, row: 2, color: .white),
                Pixel(column: 8, row: 3, color: .white),
                Pixel(column: 9, row: 2, color: .white),
                Pixel(column: 10, row: 3, color: .black),
                Pixel(column: 11, row: 3, color: .black)
            ]
        }
    }

    static func bounceOffset(
        phase: Double,
        cellSize: CGFloat,
        expression: ParrotExpression
    ) -> CGFloat {
        switch expression {
        case .idle:
            CGFloat(sin(phase * 3.1) * Double(cellSize * 0.25))
        case .happy:
            -CGFloat(abs(sin(phase * 6.4)) * Double(cellSize * 0.7))
        case .flapping:
            CGFloat(sin(phase * 8.5) * Double(cellSize * 0.42))
        case .sleeping:
            cellSize * 0.45
        }
    }

    static func wingOffset(
        for pixel: Pixel,
        phase: Double,
        cellSize: CGFloat,
        expression: ParrotExpression
    ) -> CGFloat {
        guard expression == .flapping,
              pixel.row >= 12,
              pixel.color == .yellow || pixel.color == .blue || pixel.color == .cyan else {
            return 0
        }
        return CGFloat(abs(sin(phase * 11))) * cellSize * 1.5
    }

    private static func fill(
        pixel: Pixel,
        in context: CGContext,
        originX: CGFloat,
        originY: CGFloat,
        cellSize: CGFloat,
        flippedVertically: Bool
    ) {
        let row = flippedVertically ? rowCount - pixel.row - 1 : pixel.row
        let pixelRect = CGRect(
            x: originX + CGFloat(pixel.column) * cellSize,
            y: originY + CGFloat(row) * cellSize,
            width: cellSize,
            height: cellSize
        )
        context.setFillColor(pixel.color.uiColor.cgColor)
        context.fill(pixelRect.integral)
    }
}

struct ParrotPixelView: View {
    let expression: ParrotExpression

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { timeline in
            Canvas(opaque: true, rendersAsynchronously: true) { context, size in
                drawSky(in: &context, size: size)

                let artRect = CGRect(
                    x: size.width * 0.07,
                    y: size.height * 0.05,
                    width: size.width * 0.86,
                    height: size.height * 0.92
                )
                let cellSize = floor(min(
                    artRect.width / CGFloat(ParrotPixelArt.columnCount),
                    artRect.height / CGFloat(ParrotPixelArt.rowCount)
                ))
                guard cellSize >= 1 else { return }

                let artWidth = CGFloat(ParrotPixelArt.columnCount) * cellSize
                let artHeight = CGFloat(ParrotPixelArt.rowCount) * cellSize
                let phase = timeline.date.timeIntervalSinceReferenceDate
                let bounce = ParrotPixelArt.bounceOffset(
                    phase: phase,
                    cellSize: cellSize,
                    expression: expression
                )
                let originX = artRect.midX - artWidth / 2
                let originY = artRect.midY - artHeight / 2 + bounce

                for pixel in ParrotPixelArt.pixels {
                    let wingOffset = ParrotPixelArt.wingOffset(
                        for: pixel,
                        phase: phase,
                        cellSize: cellSize,
                        expression: expression
                    )
                    draw(
                        pixel: pixel,
                        in: &context,
                        originX: originX + wingOffset,
                        originY: originY,
                        cellSize: cellSize
                    )
                }
                for pixel in ParrotPixelArt.facePixels(for: expression) {
                    draw(
                        pixel: pixel,
                        in: &context,
                        originX: originX,
                        originY: originY,
                        cellSize: cellSize
                    )
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityLabel("빨간 픽셀 앵무새")
    }

    private func drawSky(in context: inout GraphicsContext, size: CGSize) {
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .color(Color(uiColor: ParrotPixelArt.skyColor))
        )
        let unit = size.width / 20
        for block in ParrotPixelArt.cloudBlocks {
            let rect = CGRect(
                x: block.column * unit,
                y: block.row * unit,
                width: block.width * unit,
                height: block.height * unit
            ).integral
            context.fill(Path(rect), with: .color(.white.opacity(Double(block.opacity))))
        }
    }

    private func draw(
        pixel: ParrotPixelArt.Pixel,
        in context: inout GraphicsContext,
        originX: CGFloat,
        originY: CGFloat,
        cellSize: CGFloat
    ) {
        let rect = CGRect(
            x: originX + CGFloat(pixel.column) * cellSize,
            y: originY + CGFloat(pixel.row) * cellSize,
            width: cellSize,
            height: cellSize
        ).integral
        context.fill(Path(rect), with: .color(pixel.color.color))
    }
}
