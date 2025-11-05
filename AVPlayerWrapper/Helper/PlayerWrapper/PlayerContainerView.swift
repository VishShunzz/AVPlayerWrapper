//
//  PlayerContainerView.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 17/10/25.
//


import SwiftUI
import AVKit

struct PlayerContainerView: UIViewRepresentable {
    @ObservedObject var manager: PlayerManager
    
    let avPlayer: AVPlayer?
    let minScale: CGFloat
    let maxScale: CGFloat
    
    @Binding var scale: CGFloat
    @Binding var isPinching: Bool
    
    func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView(minScale: minScale,
                                maxScale: maxScale,
                                currentScale: scale,
                                onWindowReady: { layer in
            // 🔹 Call preparePIP only when the layer is in the window
            DispatchQueue.main.async {
                manager.preparePIP(with: layer)
            }
        }) { newScale in
            scale = newScale
        }
        view.backgroundColor = .black
        view.player = avPlayer
        DispatchQueue.global(qos: .background).async {
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [])
            try? AVAudioSession.sharedInstance().setActive(true)
        }
        return view
    }
    
    func updateUIView(_ uiView: PlayerUIView, context: Context) {
        // Only update player if changed
        if uiView.player !== avPlayer {
            uiView.player = avPlayer
            manager.preparePIP(with: uiView.playerLayer)
        }
        uiView.layoutSubviews()
    }
    
    static func dismantleUIView(_ uiView: PlayerUIView, coordinator: ()) {
        uiView.player = nil
    }
    
    
    // MARK: - Custom UIView for AVPlayer
    final class PlayerUIView: UIView {
        private let minScale: CGFloat
        private let maxScale: CGFloat
        private let scaleChange: (CGFloat) -> Void
        private let onWindowReady: ((AVPlayerLayer) -> Void)?
        
        private(set) var scale: CGFloat = 1.0
        private(set) var isPinching: Bool = false
        
        var videoGravity: AVLayerVideoGravity = .resizeAspect
        
        init(minScale: CGFloat, maxScale: CGFloat, currentScale: CGFloat, onWindowReady: ((AVPlayerLayer) -> Void)? = nil, scaleChange: @escaping (CGFloat) -> Void) {
            self.minScale = minScale
            self.maxScale = maxScale
            self.scaleChange = scaleChange
            self.scale = currentScale
            self.onWindowReady = onWindowReady
            super.init(frame: .zero)
            setupGesture()
        }
        
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
        
        private func setupGesture() {
            let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
            pinchGesture.cancelsTouchesInView = false
            addGestureRecognizer(pinchGesture)
        }
        
        @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
            switch gesture.state {
            case .began:
                isPinching = true
            case .changed, .ended:
                scale = min(max(gesture.scale, minScale), maxScale)
                scaleChange(scale)
            case .cancelled, .failed:
                isPinching = false
                scale = 1.0
                scaleChange(scale)
            default: break
            }
        }
        
        override func layoutSubviews() {
            super.layoutSubviews()
            playerLayer.frame = bounds
        }
        
        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil {
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    print("PlayerUIView attached to window — preparing PIP.")
                    self.onWindowReady?(self.playerLayer)
                }
            }
        }
        
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
        
        var player: AVPlayer? {
            get { playerLayer.player }
            set {
                playerLayer.player = newValue
                playerLayer.videoGravity = videoGravity
            }
        }
    }
}
