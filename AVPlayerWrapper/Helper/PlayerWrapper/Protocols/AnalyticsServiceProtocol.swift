//
//  AnalyticsServiceProtocol.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 17/10/25.
//

import Foundation
import Combine

protocol AnalyticsServiceProtocol: AnyObject {
    var events: PassthroughSubject<PlaybackEvent, Never> { get }
}

final class AnalyticsService: AnalyticsServiceProtocol {
    let events = PassthroughSubject<PlaybackEvent, Never>()
}

