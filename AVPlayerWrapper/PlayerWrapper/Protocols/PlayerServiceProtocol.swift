protocol PlayerServiceProtocol {
    var player: AVPlayer? { get }
    var currentItem: AVPlayerItem? { get }
    func replaceCurrentItem(with item: AVPlayerItem?)
    func play()
    func pause()
    func seek(to time: CMTime)
    func setRate(_ rate: Float)
}