//
//  PlayerServiceProtocol.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 17/10/25.
//


import Foundation
import AVFoundation
import Combine

protocol PlayerServiceProtocol: AnyObject {
    var player: AVPlayer? { get }
    var currentItem: AVPlayerItem? { get }
    var rate: Float { get set }

    func replaceCurrentItem(with item: AVPlayerItem?)
    func replaceCurrentPlayer(with item: AVPlayer?)
    func play()
    func pause()
    func seek(to time: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime, completion: ((Bool) -> Void)?)
    func addPeriodicTimeObserver(interval: CMTime, queue: DispatchQueue?, block: @escaping (CMTime) -> Void) -> Any
    func removeTimeObserver(_ token: Any)
    var automaticallyWaitsToMinimizeStalling: Bool { get set }
}

public final class AVPlayerService: PlayerServiceProtocol {
    public private(set) var player: AVPlayer?
    public var currentItem: AVPlayerItem? { player?.currentItem }
    public var automaticallyWaitsToMinimizeStalling: Bool {
        get { player?.automaticallyWaitsToMinimizeStalling ?? true }
        set { player?.automaticallyWaitsToMinimizeStalling = newValue }
    }

    public var rate: Float {
        get { player?.rate ?? 0 }
        set { player?.rate = newValue }
    }

    public init(player: AVPlayer = AVPlayer()) {
        self.player = player
    }

    public func replaceCurrentItem(with item: AVPlayerItem?) {
        player?.replaceCurrentItem(with: item)
    }
    
    public func replaceCurrentPlayer(with item: AVPlayer?) {
        self.player = item
    }
    
    public func play() {
        player?.play()
    }
    
    public func pause() {
        player?.pause()
    }

    public func seek(to time: CMTime, toleranceBefore: CMTime = .zero, toleranceAfter: CMTime = .zero, completion: ((Bool) -> Void)? = nil) {
        player?.seek(to: time, toleranceBefore: toleranceBefore, toleranceAfter: toleranceAfter, completionHandler: completion ?? { _ in })
    }

    public func addPeriodicTimeObserver(interval: CMTime, queue: DispatchQueue? = .main, block: @escaping (CMTime) -> Void) -> Any {
        guard let player = player else { fatalError("player missing") }
        return player.addPeriodicTimeObserver(forInterval: interval, queue: queue) { t in block(t) }
    }

    public func removeTimeObserver(_ token: Any) {
        player?.removeTimeObserver(token)
    }
    
//    func removeTimeObserverSafely() {
//        if let token = timeObserverToken {
//            player?.removeTimeObserver(token)
//            timeObserverToken = nil
//        }
//    }

}
