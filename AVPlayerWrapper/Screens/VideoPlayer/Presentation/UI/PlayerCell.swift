//
//  PlayerCell.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 24/10/25.
//

import SwiftUI
import AVFoundation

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
        ZStack {
            let player = manager.playerForUI(at: index) // implement a non-eager accessor
            PlayerContainerView(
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
//            .overlay(alignment: .topTrailing) {
//
//            }
//            
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    VStack(spacing: 20) {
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
                        Image(systemName: "heart.fill").font(.title).foregroundColor(.white)
                        Text("34.6K").foregroundColor(.white)
                        Image(systemName: "message.fill").font(.title).foregroundColor(.white)
                        Text("55").foregroundColor(.white)
                    }
                    .padding(.trailing, 10)
                }
                .padding(.bottom, 50)
                playbackControls
                .padding(.bottom, 40)
            }
            .allowsHitTesting(true)
        }
    }
    
    private var playbackControls: some View {
        HStack {
            Text(formatTime(manager.currentTime))
                .font(.caption2)
            Slider(
                value: Binding(
                    get: { manager.currentTime.seconds },
                    set: { newValue in
                        manager.seek(to: newValue)
                    }
                ),
                in: 0...(manager.duration.seconds.isFinite ? manager.duration.seconds : 1),
                onEditingChanged: { isEditing in
                    if isEditing {
                        manager.pause()
                    } else {
                        manager.play()
                    }
                }
            )
            Text(formatTime(manager.duration))
                .font(.caption2)
        }
        .padding()
    }
    
    func formatTime(_ time: CMTime) -> String {
        guard time.isNumeric, time.seconds.isFinite else { return "00:00" }
        let secs = Int(time.seconds.rounded())
        return String(format: "%02d:%02d", secs / 60, secs % 60)
    }
}
