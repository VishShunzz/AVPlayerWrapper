//
//  PlaybackMode.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 17/10/25.
//


enum PlaybackMode {
    case ottVOD, ottLive, reel
    
    var title: String {
        switch self {
        case .ottVOD: return "Video on Demand"
        case .ottLive: return "Live Streaming"
        case .reel: return "Short/Reel/Preview"
        }
    }
}
