//
//  CustomPlayerViewModel.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 17/10/25.
//

import Foundation
import Combine
import AVFoundation

class CustomPlayerViewModel: ObservableObject {
    @Published var mode: PlaybackMode
    @Published var min: CGFloat = 1.0
    @Published var max: CGFloat = 3.0
    @Published var longPressRunning: Bool = false
    @Published var currentScale: CGFloat = 1.0
    @Published var isPinching: Bool = false
    @Published var isEditingCurrentTime = false
    @Published var areControlsVisible: Bool = true
    @Published var hideTask: Task<Void, Never>?
    
    var demoURLs: [URL] = [
        "https://test-videos.co.uk/vids/bigbuckbunny/mp4/h264/1080/Big_Buck_Bunny_1080_10s_30MB.mp4",
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4",
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4",
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4",
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4",
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4",
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoyrides.mp4",
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerMeltdowns.mp4"
    ].compactMap { URL(string: $0) }
    
    init(mode: PlaybackMode) {
        self.mode = mode
    }
    
    func resetAutoHide(after seconds: Double = 1.5) {
        hideTask?.cancel()
        areControlsVisible = true
        hideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            
            areControlsVisible = false
        }
    }
    
    func userInteracted() {
        areControlsVisible = true
        resetAutoHide()
    }
    
    func formatTime(_ time: CMTime) -> String {
        guard time.isNumeric, time.seconds.isFinite else { return "00:00" }
        let secs = Int(time.seconds.rounded())
        return String(format: "%02d:%02d", secs / 60, secs % 60)
    }
}
