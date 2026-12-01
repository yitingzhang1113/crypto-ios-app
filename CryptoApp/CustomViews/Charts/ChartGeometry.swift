//
//  ChartGeometry.swift
//  CryptoApp
//
//  Pure, UIKit-free geometry for the self-drawn price chart: value → view
//  coordinate mapping, width-based downsampling, and nearest-point lookup.
//  Kept separate from the view so it can be unit-tested and reasoned about on
//  its own (coordinate transform, downsampling, nearest-point search).
//

import CoreGraphics

enum ChartGeometry {

    /// Reduce `values` to at most `maxCount` points by bucket-averaging, so we
    /// never build a path with far more points than the drawing area has pixels.
    /// Returns the input unchanged when it already fits (or input is tiny).
    static func downsample(_ values: [Double], maxCount: Int) -> [Double] {
        guard maxCount > 1, values.count > maxCount else { return values }
        var result = [Double]()
        result.reserveCapacity(maxCount)
        let bucketSize = Double(values.count) / Double(maxCount)
        for bucket in 0..<maxCount {
            let start = Int(Double(bucket) * bucketSize)
            let end = min(values.count, Int(Double(bucket + 1) * bucketSize))
            guard start < end else { continue }
            let slice = values[start..<end]
            result.append(slice.reduce(0, +) / Double(slice.count))
        }
        return result.isEmpty ? values : result
    }

    /// Horizontal position for a sample index. Evenly spaces samples across the
    /// insettable drawing area. Single-sample series collapse to the mid-x.
    static func x(forIndex index: Int, count: Int, in rect: CGRect, inset: CGFloat) -> CGFloat {
        guard count > 1 else { return rect.midX }
        let usableWidth = rect.width - 2 * inset
        let fraction = CGFloat(index) / CGFloat(count - 1)
        return rect.minX + inset + usableWidth * fraction
    }

    /// Vertical position for a value, inverted for screen coordinates. A flat
    /// series (minValue == maxValue) is centred to avoid divide-by-zero.
    static func y(forValue value: Double, minValue: Double, maxValue: Double, in rect: CGRect, inset: CGFloat) -> CGFloat {
        let usableHeight = rect.height - 2 * inset
        let normalized: CGFloat
        if maxValue > minValue {
            normalized = CGFloat((value - minValue) / (maxValue - minValue))
        } else {
            normalized = 0.5
        }
        return rect.maxY - inset - usableHeight * normalized
    }

    /// Nearest sample index to a touch x-coordinate, clamped into range.
    static func nearestIndex(toX touchX: CGFloat, count: Int, in rect: CGRect, inset: CGFloat) -> Int {
        guard count > 1 else { return 0 }
        let usableWidth = rect.width - 2 * inset
        guard usableWidth > 0 else { return 0 }
        let fraction = (touchX - rect.minX - inset) / usableWidth
        let index = Int((fraction * CGFloat(count - 1)).rounded())
        return min(max(index, 0), count - 1)
    }

    /// CGPoints for a value series within `rect`.
    static func points(for values: [Double], in rect: CGRect, inset: CGFloat) -> [CGPoint] {
        guard !values.isEmpty else { return [] }
        let minValue = values.min() ?? 0
        let maxValue = values.max() ?? 0
        return values.enumerated().map { index, value in
            CGPoint(x: x(forIndex: index, count: values.count, in: rect, inset: inset),
                    y: y(forValue: value, minValue: minValue, maxValue: maxValue, in: rect, inset: inset))
        }
    }
}
