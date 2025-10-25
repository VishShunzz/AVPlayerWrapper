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
    @StateObject private var manager: PlayerManager
   

    init(viewModel: CustomPlayerViewModel) {
        self.viewModel = viewModel
        _manager = StateObject(wrappedValue: PlayerManager(mode: viewModel.mode))
    }

    var body: some View {
        ZStack {
            switch viewModel.mode {
            case .ottLive, .ottVOD:
                ottPlayer
            case .reel:
                reelsPlayer
            }
        }
        .ignoresSafeArea()
        // Use task(id:) so loading is cancelable and tied to inputs
        .task {
            // Ensure manager is in the correct mode when the mode changes
            manager.load(urls: viewModel.demoURLs, as: viewModel.mode)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.2)) {
                viewModel.resetAutoHide()
            }
        }
        .onChange(of: manager.isPlaying) { _ in
            // Showing controls when play/pause changes feels responsive and resets the timer
            withAnimation(.easeIn(duration: 0.15)) {
                viewModel.userInteracted()
            }
        }
    }

    private var ottPlayer: some View {
        VStack {
            PlayerContainerView(
                manager: manager,
                avPlayer: manager.currentPlayer,
                minScale: viewModel.min,
                maxScale: viewModel.max,
                scale: $viewModel.currentScale,
                isPinching: $viewModel.isPinching
            )
            .aspectRatio(16/9, contentMode: .fit)
            .overlay(playPauseOverlay, alignment: .center)
            .clipped() // avoid offscreen rendering

            playbackControls
        }
        .onAppear { manager.play() }
        .onDisappear { manager.pause() }
        .overlay {
            if manager.isBuffering {
                ProgressView()
                    .progressViewStyle(.circular)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .background(Color.clear)
                    .allowsHitTesting(false)
            }
        }
    }

    private var reelsPlayer: some View {
        ZStack {
            GeometryReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        ForEach(viewModel.demoURLs.indices, id: \.self) { index in
                            // Only create/access player when the cell is visible
                            PlayerCell(
                                index: index,
                                size: proxy.size,
                                manager: manager,
                                min: viewModel.min,
                                max: viewModel.max,
                                scale: $viewModel.currentScale,
                                isPinching: $viewModel.isPinching
                            )
                            .onTapGesture {
                                withAnimation(.easeIn(duration: 0.15)) {
                                    viewModel.userInteracted()
                                }
                            }
                            .overlay(playPauseOverlay, alignment: .center)
                        }
                    }
                }
                .scrollTargetBehavior(.paging)
                .ignoresSafeArea()
            }

            VStack {
                Spacer()
                HStack {
                    Spacer()
                    VStack(spacing: 20) {
                        Image(systemName: "heart.fill").font(.title).foregroundColor(.white)
                        Text("34.6K").foregroundColor(.white)
                        Image(systemName: "message.fill").font(.title).foregroundColor(.white)
                        Text("55").foregroundColor(.white)
                    }
                    .padding(.trailing, 10)
                }
                .padding(.bottom, 100)
            }
            .allowsHitTesting(true)
        }
        .ignoresSafeArea()
    }


    private var playPauseOverlay: some View {
        Group {
            if viewModel.areControlsVisible {
                Button {
                    manager.togglePlayPause()
                    withAnimation(.easeIn(duration: 0.15)) {
                        viewModel.userInteracted()
                    }
                } label: {
                    Image(systemName: manager.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 56))
                        .foregroundColor(.white)
                        .opacity(0.9)
                        .shadow(radius: 2)
                }
                .buttonStyle(.plain)
                .transition(.opacity)
                .onAppear {
                    // Ensure the hide timer is active whenever the overlay appears
                    withAnimation(.easeOut(duration: 0.2)) {
                        viewModel.resetAutoHide()
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.areControlsVisible)
    }

    private var playbackControls: some View {
        HStack {
            Text(viewModel.formatTime(manager.currentTime))
            Slider(value: Binding(
                get: {
                    let duration = max(manager.duration.seconds, 0.001)
                    return manager.currentTime.seconds / duration
                },
                set: {
                    let duration = manager.duration.seconds
                    guard duration.isFinite, duration > 0 else { return }
                    manager.seek(to: $0 * duration)
                }
            ))
            Text(viewModel.formatTime(manager.duration))
        }
        .padding()
    }

}
