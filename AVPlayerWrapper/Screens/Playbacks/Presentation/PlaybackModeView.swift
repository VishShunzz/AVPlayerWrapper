//
//  PlaybackModeView.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 17/10/25.
//

import SwiftUI

struct PlaybackModeView: View {
    private var list: [PlaybackMode] = [.ottVOD, .ottLive, .reel]
    var body: some View {
        NavigationStack {
            List {
                ForEach(list, id: \.self) { mode in
                    NavigationLink(value: mode) {
                        Text("Playback Mode: \(mode.title)")
                    }
                }
            }
            .navigationTitle("Playback Modes")
            .navigationDestination(for: PlaybackMode.self) { mode in
                CustomPlayerView(viewModel: CustomPlayerViewModel(mode: mode))
            }
        }
    }
}

#Preview {
    PlaybackModeView()
}
