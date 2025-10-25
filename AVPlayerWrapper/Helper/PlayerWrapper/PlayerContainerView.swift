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
    
    func makeUIView(context: Context) -> UIView {
        let view = PlayerUIView(minScale: minScale, maxScale: maxScale, currentScale: scale, scaleChange: { scale = $0 })
        view.backgroundColor = .black
        view.player = avPlayer
        view.player?.play()
        manager.preparePIP(with: view.playerLayer)
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        (uiView as? PlayerUIView)?.player = avPlayer
        uiView.layoutSubviews()        
        if (uiView as? PlayerUIView)?.playerLayer.player !== avPlayer {
            manager.preparePIP(with: (uiView as? PlayerUIView)?.playerLayer)
        }
    }
    
    static func dismantleUIView(_ uiView: PlayerUIView, coordinator: ()) {
        uiView.playerLayer.player = nil
    }
    
    final class PlayerUIView: UIView {
        override func layoutSubviews() {
            super.layoutSubviews()
            playerLayer.frame = bounds
        }
        
        let minScale: CGFloat
        let maxScale: CGFloat
        var isPinching: Bool = false
        var scale: CGFloat = 1.0
        let scaleChange: (CGFloat) -> Void
        var videoGravity: AVLayerVideoGravity = .resizeAspect
        
        init(minScale: CGFloat, maxScale: CGFloat, currentScale: CGFloat, scaleChange: @escaping (CGFloat) -> Void) {
            self.minScale = minScale
            self.maxScale = maxScale
            self.scale = currentScale
            self.scaleChange = scaleChange
            super.init(frame: .zero)
            let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(pinch(gesture:)))
            pinchGesture.cancelsTouchesInView = false
            addGestureRecognizer(pinchGesture)
        }
        
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
        
        @objc private func pinch(gesture: UIPinchGestureRecognizer) {
            switch gesture.state {
            case .began:
                isPinching = true
            case .changed, .ended:
                if gesture.scale <= minScale {
                    scale = minScale
                } else if gesture.scale >= maxScale {
                    scale = maxScale
                } else {
                    scale = gesture.scale
                }
                scaleChange(scale)
            case .cancelled, .failed:
                isPinching = false
                scale = 1.0
            default:
                break
            }
        }
        
        override static var layerClass: AnyClass {
            return AVPlayerLayer.self
        }
        
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
        
        var player: AVPlayer? {
            get {
                playerLayer.player
            }
            set {
                playerLayer.videoGravity = videoGravity
                playerLayer.player = newValue
            }
        }
    }
}
