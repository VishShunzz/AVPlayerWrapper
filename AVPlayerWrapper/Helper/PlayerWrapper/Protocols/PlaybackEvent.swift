//
//  PlaybackEvent.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 19/10/25.
//


enum PlaybackEvent {
    case play(index: Int?)
    case pause(index: Int?)
    case readyToPlay(index: Int?)
    case finished(index: Int?)
    case error(Error, index: Int?)
    case timeUpdate(current: Double, duration: Double, index: Int?)
    case rebuffer(index: Int?)
    case subtitleChanged(language: String?)
    case speedChanged(rate: Float)
}
