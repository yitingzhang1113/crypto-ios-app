//
//  PriceChartView.swift
//  CryptoApp
//
//  A self-drawn price chart. Replaces the third-party Charts dependency on the
//  Coin Detail screen.
//
//   * Core Animation draws the price curve: two CAShapeLayers (stroked line +
//     area fill) animated with CABasicAnimation (draw-in on first show, fade on
//     range switch).
//   * Core Graphics draws everything static and interactive in `draw(_:)`: the
//     grid and the scrubbing crosshair + marker + value readout.
//
//  Handles the awkward inputs explicitly: empty series, a single point, and a
//  perfectly flat series. Series longer than the drawing area are downsampled
//  (see ChartGeometry) so the path never has more points than pixels.
//

import UIKit

final class PriceChartView: UIView {

    enum Animation {
        case none   // update instantly
        case draw   // stroke the curve on from left to right (first appearance)
        case fade   // cross-fade the new curve in (range switch)
    }

    /// Curve / fill tint. Set by the owner (green when up, red when down).
    var lineColor: UIColor = .systemGreen {
        didSet { applyColors() }
    }

    /// Reports the scrubbed value while the user drags; `nil` when scrubbing ends.
    var onScrub: ((Double?) -> Void)?

    /// Padding around the plotted curve. Smaller values suit compact sparklines.
    var inset: CGFloat = 14

    /// Draw the background grid (off for compact list sparklines).
    var showsGrid = true

    /// Enable scrub-to-inspect (off for list sparklines inside a scrolling cell).
    var isScrubEnabled = true {
        didSet { scrubGesture?.isEnabled = isScrubEnabled }
    }

    private var rawValues: [Double] = []
    private var displayValues: [Double] = []
    private var points: [CGPoint] = []
    private var selectedIndex: Int?

    private let lineLayer = CAShapeLayer()
    private let fillLayer = CAShapeLayer()
    private var pendingAnimation: Animation?
    private var scrubGesture: UILongPressGestureRecognizer?

    private var reduceMotion: Bool { UIAccessibility.isReduceMotionEnabled }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        backgroundColor = .clear
        contentMode = .redraw
        isUserInteractionEnabled = true

        fillLayer.strokeColor = UIColor.clear.cgColor
        lineLayer.fillColor = UIColor.clear.cgColor
        lineLayer.lineWidth = 2
        lineLayer.lineJoin = .round
        lineLayer.lineCap = .round
        layer.addSublayer(fillLayer)
        layer.addSublayer(lineLayer)
        applyColors()

        // minimumPressDuration 0 → the recogniser begins immediately and its
        // `.changed` updates track the finger, giving a scrub interaction.
        let scrub = UILongPressGestureRecognizer(target: self, action: #selector(handleScrub(_:)))
        scrub.minimumPressDuration = 0
        addGestureRecognizer(scrub)
        scrubGesture = scrub
    }

    // MARK: - Public API

    func setData(_ values: [Double], animation: Animation) {
        rawValues = values
        selectedIndex = nil
        onScrub?(nil)
        if bounds.width > 0 {
            rebuild(animation: animation)
        } else {
            // Not laid out yet — defer to layoutSubviews.
            pendingAnimation = animation
            setNeedsLayout()
        }
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        fillLayer.frame = bounds
        lineLayer.frame = bounds
        guard !rawValues.isEmpty else { return }
        let animation = pendingAnimation ?? .none
        pendingAnimation = nil
        rebuild(animation: animation)
    }

    // MARK: - Curve construction (Core Animation)

    private func rebuild(animation: Animation) {
        guard bounds.width > 0 else { return }

        // Roughly one sample per 2pt of width — no point drawing more.
        let target = max(2, Int(bounds.width / 2))
        displayValues = ChartGeometry.downsample(rawValues, maxCount: target)
        points = ChartGeometry.points(for: displayValues, in: bounds, inset: inset)

        let linePath = makeLinePath()
        let fillPath = makeFillPath()
        let effective: Animation = reduceMotion ? .none : animation

        switch effective {
        case .none:
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            lineLayer.path = linePath.cgPath
            fillLayer.path = fillPath.cgPath
            lineLayer.removeAllAnimations()
            fillLayer.removeAllAnimations()
            lineLayer.opacity = 1
            fillLayer.opacity = 1
            CATransaction.commit()

        case .draw:
            lineLayer.path = linePath.cgPath
            fillLayer.path = fillPath.cgPath
            lineLayer.opacity = 1
            fillLayer.opacity = 1
            let stroke = CABasicAnimation(keyPath: "strokeEnd")
            stroke.fromValue = 0
            stroke.toValue = 1
            stroke.duration = 0.6
            stroke.timingFunction = CAMediaTimingFunction(name: .easeOut)
            lineLayer.add(stroke, forKey: "draw")
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0
            fade.toValue = 1
            fade.duration = 0.6
            fillLayer.add(fade, forKey: "fade")

        case .fade:
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            lineLayer.path = linePath.cgPath
            fillLayer.path = fillPath.cgPath
            CATransaction.commit()
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0
            fade.toValue = 1
            fade.duration = 0.3
            lineLayer.add(fade, forKey: "fade")
            fillLayer.add(fade, forKey: "fade")
        }

        setNeedsDisplay()
    }

    private func makeLinePath() -> UIBezierPath {
        let path = UIBezierPath()
        guard let first = points.first else { return path }
        if points.count == 1 {
            // Single data point → a flat line so there's still something to see.
            path.move(to: CGPoint(x: bounds.minX + inset, y: first.y))
            path.addLine(to: CGPoint(x: bounds.maxX - inset, y: first.y))
            return path
        }
        path.move(to: first)
        for point in points.dropFirst() { path.addLine(to: point) }
        return path
    }

    private func makeFillPath() -> UIBezierPath {
        let path = UIBezierPath()
        guard let first = points.first else { return path }
        let baseline = bounds.maxY - inset
        let leading = bounds.minX + inset
        let trailing = bounds.maxX - inset

        if points.count == 1 {
            path.move(to: CGPoint(x: leading, y: baseline))
            path.addLine(to: CGPoint(x: leading, y: first.y))
            path.addLine(to: CGPoint(x: trailing, y: first.y))
            path.addLine(to: CGPoint(x: trailing, y: baseline))
            path.close()
            return path
        }

        path.move(to: CGPoint(x: first.x, y: baseline))
        path.addLine(to: first)
        for point in points.dropFirst() { path.addLine(to: point) }
        if let last = points.last {
            path.addLine(to: CGPoint(x: last.x, y: baseline))
        }
        path.close()
        return path
    }

    private func applyColors() {
        lineLayer.strokeColor = lineColor.cgColor
        fillLayer.fillColor = lineColor.withAlphaComponent(0.15).cgColor
    }

    // MARK: - Grid + crosshair (Core Graphics)

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        if showsGrid {
            drawGrid(in: context, rect: rect)
        }
        drawCrosshair(in: context, rect: rect)
    }

    private func drawGrid(in context: CGContext, rect: CGRect) {
        context.setStrokeColor(UIColor.systemGray.withAlphaComponent(0.2).cgColor)
        context.setLineWidth(0.5)
        let rows = 4
        let usableHeight = rect.height - 2 * inset
        for row in 0...rows {
            let y = rect.minY + inset + usableHeight * CGFloat(row) / CGFloat(rows)
            context.move(to: CGPoint(x: rect.minX + inset, y: y))
            context.addLine(to: CGPoint(x: rect.maxX - inset, y: y))
        }
        context.strokePath()
    }

    private func drawCrosshair(in context: CGContext, rect: CGRect) {
        guard let index = selectedIndex, index < points.count, index < displayValues.count else { return }
        let point = points[index]

        context.setStrokeColor(UIColor.white.withAlphaComponent(0.6).cgColor)
        context.setLineWidth(1)
        context.move(to: CGPoint(x: point.x, y: rect.minY + inset))
        context.addLine(to: CGPoint(x: point.x, y: rect.maxY - inset))
        context.strokePath()

        let radius: CGFloat = 4
        context.setFillColor(lineColor.cgColor)
        context.fillEllipse(in: CGRect(x: point.x - radius, y: point.y - radius,
                                       width: radius * 2, height: radius * 2))

        let text = String(format: "$%.2f", displayValues[index]) as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: UIColor.white,
        ]
        let size = text.size(withAttributes: attributes)
        let clampedX = min(max(point.x - size.width / 2, rect.minX + inset),
                           rect.maxX - inset - size.width)
        text.draw(at: CGPoint(x: clampedX, y: rect.minY), withAttributes: attributes)
    }

    // MARK: - Scrubbing (gesture → nearest point)

    @objc private func handleScrub(_ gesture: UILongPressGestureRecognizer) {
        switch gesture.state {
        case .began, .changed:
            guard !displayValues.isEmpty else { return }
            let touchX = gesture.location(in: self).x
            let index = ChartGeometry.nearestIndex(toX: touchX, count: displayValues.count,
                                                   in: bounds, inset: inset)
            selectedIndex = index
            setNeedsDisplay()
            onScrub?(displayValues[index])
        case .ended, .cancelled, .failed:
            selectedIndex = nil
            setNeedsDisplay()
            onScrub?(nil)
        default:
            break
        }
    }
}
