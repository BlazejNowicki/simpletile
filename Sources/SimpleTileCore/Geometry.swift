import CoreGraphics

public enum TileTarget: Sendable, Equatable {
    case left, right, fill
}

public enum Direction: Sendable, Equatable {
    case left, right
}

/// All rects are in AX coordinates: origin at the top-left of the primary display, y grows downward.
public enum Geometry {
    /// The left half gets the extra point when the width is odd.
    public static func tile(_ target: TileTarget, in area: CGRect) -> CGRect {
        let leftWidth = (area.width / 2).rounded(.up)
        switch target {
        case .fill:
            return area
        case .left:
            return CGRect(x: area.minX, y: area.minY, width: leftWidth, height: area.height)
        case .right:
            return CGRect(
                x: area.minX + leftWidth, y: area.minY,
                width: area.width - leftWidth, height: area.height)
        }
    }

    /// AppKit rects have their origin at the bottom-left of the primary display, with y growing upward.
    public static func axRect(fromAppKit rect: CGRect, primaryDisplayHeight: CGFloat) -> CGRect {
        CGRect(
            x: rect.minX, y: primaryDisplayHeight - rect.maxY,
            width: rect.width, height: rect.height)
    }

    /// Index of the area that overlaps `rect` the most, or nil when none overlaps.
    public static func bestArea(for rect: CGRect, among areas: [CGRect]) -> Int? {
        var best: (index: Int, overlap: CGFloat)?
        for (index, area) in areas.enumerated() {
            let overlap = rect.intersection(area)
            guard !overlap.isNull else { continue }
            let size = overlap.width * overlap.height
            if size > 0, size > (best?.overlap ?? 0) {
                best = (index, size)
            }
        }
        return best?.index
    }

    /// Index of the area whose center is horizontally nearest on the given side of `areas[index]`'s center.
    /// Ties go to the vertically nearest.
    public static func neighbor(of index: Int, _ direction: Direction, among areas: [CGRect]) -> Int? {
        let origin = areas[index]
        var best: (index: Int, dx: CGFloat, dy: CGFloat)?
        for (candidate, area) in areas.enumerated() {
            let dx = direction == .left ? origin.midX - area.midX : area.midX - origin.midX
            let dy = abs(area.midY - origin.midY)
            guard dx > 0 else { continue }
            if let best, (best.dx, best.dy) <= (dx, dy) { continue }
            best = (candidate, dx, dy)
        }
        return best?.index
    }

    /// Maps `rect` from one area to another, scaling offsets and size. Edges are rounded independently,
    /// so rects that touch before the transfer still touch after it.
    public static func transfer(_ rect: CGRect, from source: CGRect, to target: CGRect) -> CGRect {
        func x(_ value: CGFloat) -> CGFloat {
            (target.minX + (value - source.minX) * target.width / source.width).rounded()
        }
        func y(_ value: CGFloat) -> CGFloat {
            (target.minY + (value - source.minY) * target.height / source.height).rounded()
        }
        let minX = x(rect.minX)
        let minY = y(rect.minY)
        return CGRect(x: minX, y: minY, width: x(rect.maxX) - minX, height: y(rect.maxY) - minY)
    }
}
