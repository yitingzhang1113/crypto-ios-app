//
//  TransactionSuccessView.swift
//  CryptoApp
//
//  One-shot success feedback shown after an order fills.
//
//  Lottie is the intended animation path: drop a `success.json` into the app
//  bundle and add `pod 'lottie-ios'`. This file compiles and runs WITHOUT the
//  pod — `#if canImport(Lottie)` gates the Lottie code, and a hand-drawn Core
//  Animation checkmark is the fallback. Reduce Motion shows a static checkmark.
//

import UIKit
#if canImport(Lottie)
import Lottie
#endif

final class TransactionSuccessView: UIView {

    private let card = UIView()
    private let messageLabel = UILabel()
    private let circleLayer = CAShapeLayer()
    private let checkLayer = CAShapeLayer()
    #if canImport(Lottie)
    private var lottieView: LottieAnimationView?
    #endif

    private var reduceMotion: Bool { UIAccessibility.isReduceMotionEnabled }

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }

    /// Present over `parent`, animate once, then auto-dismiss and call `completion`.
    static func present(over parent: UIView, message: String, completion: @escaping () -> Void) {
        let view = TransactionSuccessView(frame: parent.bounds)
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        parent.addSubview(view)
        view.play(message: message, completion: completion)
    }

    private func configure() {
        backgroundColor = UIColor.black.withAlphaComponent(0.6)

        card.translatesAutoresizingMaskIntoConstraints = false
        card.backgroundColor = UIColor(white: 0.12, alpha: 1)
        card.layer.cornerRadius = 16
        addSubview(card)

        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        messageLabel.textColor = .white
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0
        messageLabel.font = UIFont.preferredFont(forTextStyle: .headline)
        messageLabel.adjustsFontForContentSizeCategory = true
        card.addSubview(messageLabel)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(equalToConstant: 220),

            messageLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            messageLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            messageLabel.topAnchor.constraint(equalTo: card.topAnchor, constant: 120),
            messageLabel.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -20),
        ])
    }

    private func play(message: String, completion: @escaping () -> Void) {
        messageLabel.text = message
        layoutIfNeeded()

        let didUseLottie = tryPlayLottie()
        if !didUseLottie {
            drawCheckmark(animated: !reduceMotion)
        }

        let duration: TimeInterval = reduceMotion ? 0.8 : 1.4
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            guard let self = self else { completion(); return }
            UIView.animate(withDuration: 0.25, animations: {
                self.alpha = 0
            }, completion: { _ in
                self.removeFromSuperview()
                completion()
            })
        }
    }

    // MARK: - Lottie (optional)

    private func tryPlayLottie() -> Bool {
        #if canImport(Lottie)
        let animationView = LottieAnimationView(name: "success")
        guard animationView.animation != nil else { return false } // JSON not bundled
        animationView.translatesAutoresizingMaskIntoConstraints = false
        animationView.contentMode = .scaleAspectFit
        animationView.loopMode = .playOnce
        card.addSubview(animationView)
        NSLayoutConstraint.activate([
            animationView.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            animationView.centerXAnchor.constraint(equalTo: card.centerXAnchor),
            animationView.widthAnchor.constraint(equalToConstant: 100),
            animationView.heightAnchor.constraint(equalToConstant: 100),
        ])
        lottieView = animationView
        if reduceMotion {
            animationView.currentProgress = 1 // show final frame, no motion
        } else {
            animationView.play()
        }
        return true
        #else
        return false
        #endif
    }

    // MARK: - Core Animation fallback

    private func drawCheckmark(animated: Bool) {
        let size: CGFloat = 100
        let center = CGPoint(x: 110, y: 62) // relative to the 220pt-wide card
        let circleRect = CGRect(x: center.x - size / 2, y: 12, width: size, height: size)

        let circlePath = UIBezierPath(ovalIn: circleRect)
        circleLayer.path = circlePath.cgPath
        circleLayer.strokeColor = UIColor.systemGreen.cgColor
        circleLayer.fillColor = UIColor.clear.cgColor
        circleLayer.lineWidth = 4

        let check = UIBezierPath()
        check.move(to: CGPoint(x: circleRect.minX + size * 0.28, y: circleRect.minY + size * 0.52))
        check.addLine(to: CGPoint(x: circleRect.minX + size * 0.45, y: circleRect.minY + size * 0.68))
        check.addLine(to: CGPoint(x: circleRect.minX + size * 0.74, y: circleRect.minY + size * 0.34))
        checkLayer.path = check.cgPath
        checkLayer.strokeColor = UIColor.systemGreen.cgColor
        checkLayer.fillColor = UIColor.clear.cgColor
        checkLayer.lineWidth = 5
        checkLayer.lineCap = .round
        checkLayer.lineJoin = .round

        card.layer.addSublayer(circleLayer)
        card.layer.addSublayer(checkLayer)

        guard animated else { return }
        let stroke = CABasicAnimation(keyPath: "strokeEnd")
        stroke.fromValue = 0
        stroke.toValue = 1
        stroke.duration = 0.5
        stroke.timingFunction = CAMediaTimingFunction(name: .easeOut)
        circleLayer.add(stroke, forKey: "circle")

        let checkStroke = CABasicAnimation(keyPath: "strokeEnd")
        checkStroke.fromValue = 0
        checkStroke.toValue = 1
        checkStroke.duration = 0.3
        checkStroke.beginTime = CACurrentMediaTime() + 0.45
        checkStroke.timingFunction = CAMediaTimingFunction(name: .easeOut)
        checkStroke.fillMode = .backwards
        checkLayer.add(checkStroke, forKey: "check")
    }
}
