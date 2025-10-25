//
//  CustomPlayerView.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 17/10/25.
//

import SwiftUI
import AVFoundation

struct CustomPlayerView: View {
    @ObservedObject var viewModel: CustomPlayerViewModel

    var body: some View {
        
            ZStack {
                if let thumbnail = viewModel.manager.thumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                }
                switch viewModel.mode {
                case .ottLive, .ottVOD:
                    ottPlayer
                case.reel:
                    reelsPlayer
                }
                
            }
            .background(Color.black)
        }

//        private var controlOverlay: some View {
//            HStack {
//                Button(action: {
//                    viewModel.manager.togglePlayPause()
//                }) {
//                    Image(systemName: viewModel.manager.isPlaying ? "pause.circle" : "play.circle")
//                        .foregroundColor(.white)
//                        .font(.system(size: 36))
//                }
//                Spacer()
//                Menu {
//                    Button("0.5x") { viewModel.manager.setSpeed(0.5) }
//                    Button("1x") { viewModel.manager.setSpeed(1.0) }
//                    Button("1.5x") { viewModel.manager.setSpeed(1.5) }
//                    Button("2x") { viewModel.manager.setSpeed(2.0) }
//                } label: {
//                    Image(systemName: "speedometer")
//                        .foregroundColor(.white)
//                        .font(.system(size: 28))
//                }
//            }.padding()
//        }
//    
    
    private var ottPlayer: some View {
            VStack {
                PlayerContainerView(avPlayer: viewModel.manager.currentPlayer)
                    .aspectRatio(16/9, contentMode: .fit)
                    .overlay(playPauseOverlay, alignment: .center)

                playbackControls
            }
            .onAppear {
                
                viewModel.manager.play()
            }
            .onDisappear { viewModel.manager.pause()
            }
        }

        private var reelsPlayer: some View {
            TabView(selection: $viewModel.manager.currentIndex) {
                ForEach(managerURLs.indices, id: \.self) { index in
                    PlayerContainerView(avPlayer: viewModel.manager.currentIndex == index ? viewModel.manager.currentPlayer : nil)
                        .tag(index)
//                        .onAppear { viewModel.manager.playReel(at: index) }
                        .onDisappear { viewModel.manager.pause() }
                        .ignoresSafeArea()
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .background(Color.black)
        }

        private var managerURLs: [URL] {
            Mirror(reflecting: viewModel.manager).children.first { $0.label == "urls" }?.value as? [URL] ?? []
        }

        private var playPauseOverlay: some View {
            Button(action: { viewModel.manager.togglePlayPause() }) {
                Image(systemName: viewModel.manager.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 56))
                    .foregroundColor(.white)
                    .opacity(0.8)
            }
        }

        private var playbackControls: some View {
            HStack {
                Text(formatTime(viewModel.manager.currentTime))
                Slider(value: Binding(
                    get: {
                        viewModel.manager.currentTime.seconds / viewModel.manager.duration.seconds
                    },
                    set: {
                        viewModel.manager.seek(to: $0 * viewModel.manager.duration.seconds)
                    }
                ))
                Text(formatTime(viewModel.manager.duration))
            }
            .padding()
        }

        private func formatTime(_ time: CMTime) -> String {
            guard time.isNumeric else { return "00:00" }
            let secs = Int(time.seconds)
            return String(format: "%02d:%02d", secs / 60, secs % 60)
        }
}

