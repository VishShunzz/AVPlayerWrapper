import SwiftUI
import AVKit

struct PlayerContainerView: UIViewRepresentable {
    let avPlayer: AVPlayer?

    func makeUIView(context: Context) -> UIView {
        let view = PlayerUIView()
        view.playerLayer.videoGravity = .resizeAspectFill
        view.player = avPlayer
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        (uiView as? PlayerUIView)?.player = avPlayer
    }

    final class PlayerUIView: UIView {
        let playerLayer = AVPlayerLayer()
        var player: AVPlayer? {
            get { playerLayer.player }
            set { playerLayer.player = newValue }
        }
        override init(frame: CGRect) {
            super.init(frame: frame)
            layer.addSublayer(playerLayer)
            backgroundColor = .black
        }
        required init?(coder: NSCoder) { fatalError() }
        override func layoutSubviews() {
            super.layoutSubviews()
            playerLayer.frame = bounds
        }
    }
}
