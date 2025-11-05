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
        
        .onAppear {
            withAnimation(.easeOut(duration: 0.2)) {
                viewModel.resetAutoHide()
            }
        }
        .onChange(of: manager.isPlaying) { _ in
            withAnimation(.easeIn(duration: 0.15)) {
                viewModel.userInteracted()
            }
        }
    }

    private var ottPlayer: some View {
        VStack {
            ZStack {
                    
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
                .clipped()
                HStack(alignment: .top) {
                    Spacer()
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
                .frame(alignment: .topTrailing)
            }

            playbackControls
        }
        .onAppear { manager.play() }
        .onDisappear { manager.pause() }
                .task {
            manager.load(url: viewModel.demoURLs[2], as: viewModel.mode)
        }
        .onTapGesture {
            withAnimation(.easeIn(duration: 0.15)) {
                viewModel.userInteracted()
            }
        }
    }

    private var reelsPlayer: some View {
        ZStack {
            GeometryReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        ForEach(viewModel.demoURLs.indices, id: \.self) { index in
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
        }
        .ignoresSafeArea()
        .task {
            manager.load(urls: viewModel.demoURLs, as: viewModel.mode)
        }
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
            Text(viewModel.formatTime(manager.duration))
        }
        .padding()
    }
}
