//
//  PlaybackModeDetailView.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 24/10/25.
//

import SwiftUI

struct PlaybackModeDetailView: View {
    let mode: PlaybackMode
    var body: some View {
        VStack(spacing: 16) {
            Text("Selected Mode")
                .font(.headline)
            Text(String(describing: mode))
                .font(.largeTitle)
                .bold()
        }
        .padding()
        .navigationTitle(String(describing: mode))
        .navigationBarTitleDisplayMode(.inline)
    }
}
