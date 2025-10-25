//
//  PlayerCell.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 24/10/25.
//

import SwiftUI

struct PlayerCell: View {
    let index: Int
    let size: CGSize
    @ObservedObject var manager: PlayerManager
    let min: CGFloat
    let max: CGFloat
    @Binding var scale: CGFloat
    @Binding var isPinching: Bool

    var body: some View {
        // Defer player access until visible
        let player = manager.playerForUI(at: index) // implement a non-eager accessor

        return PlayerContainerView(
            manager: manager,
            avPlayer: player,
            minScale: min,
            maxScale: max,
            scale: $scale,
            isPinching: $isPinching
        )
        .frame(width: size.width, height: size.height)
        .clipped()
        .aspectRatio(contentMode: .fit)
        .scrollTargetLayout()
        .ignoresSafeArea()
        .containerRelativeFrame(.vertical)
        .onAppear {
            manager.playReel(at: index)
        }
        .onDisappear {
            manager.stopReel(at: index)
        }
        .overlay(alignment: .topTrailing) {
            if manager.isPipPossible {
                Button {
                    manager.togglePIP()
                } label: {
                    Image(systemName: manager.isPipActive ? "arrow.up.right.and.arrow.down.left" : "rectangle.on.rectangle")
                        .font(.system(size: 20))
                        .padding(10)
                        .background(Color.black.opacity(0.6))
                        .clipShape(Circle())
                        .foregroundColor(.white)
                }
                .padding()
            }
        }
    }
}
