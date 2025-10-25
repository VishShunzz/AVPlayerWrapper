//
//  PlayerManager.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 17/10/25.
//

import AVKit
import Combine

final class PlayerManager: NSObject, ObservableObject {
    // MARK: - Published for UI
    @Published public private(set) var currentPlayer: AVPlayer?
    @Published public private(set) var isPlaying: Bool = false
    @Published public private(set) var isBuffering: Bool = false
    @Published public private(set) var currentTime: CMTime = .zero
    @Published public private(set) var duration: CMTime = .zero
    @Published public private(set) var thumbnail: UIImage?
    @Published public var currentIndex: Int = 0
    @Published public private(set) var mode: PlaybackMode
    @Published public private(set) var isPipActive: Bool = false
    @Published public private(set) var isPipPossible: Bool = AVPictureInPictureController.isPictureInPictureSupported()
        
    
    // dependencies (inject)
    private let preloader: AssetPreloaderProtocol
    private let thumbnailManager: ThumbnailManagerProtocol
    private let subtitleManager: SubtitleManagerProtocol
    private let analytics: AnalyticsServiceProtocol
    private let playerFactory: (Int) -> PlayerServiceProtocol
    
    // internal
    private var pipController: AVPictureInPictureController?
    private var urls: [URL] = []
    private var thumbs: [URL?] = []
    private var timeObservers: [Int: (player: AVPlayer, token: Any)] = [:]
    private var playerPool: [Int: PlayerServiceProtocol] = [:]
    private var timeObserverTokens: [Int: Any] = [:]
    private var cancellables = Set<AnyCancellable>()
    
    // config
    public struct Config {
        public var reelBufferSeconds: TimeInterval = 2
        public var ottBufferSeconds: TimeInterval = 8
        public var maxPoolDistance = 3
        public var useLLHLSParam = true
        public var llHLSQueryParam = "hlsLL=1"
        public var timeObserverInterval: CMTime = CMTime(seconds: 0.5, preferredTimescale: 600)
        public init() {}
    }
    private let config: Config
    
    public init(mode: PlaybackMode,
                urls: [URL] = [],
                thumbs: [URL?] = [],
                config: Config = .init(),
                preloader: AssetPreloaderProtocol = AssetPreloader(),
                thumbnailManager: ThumbnailManagerProtocol = ThumbnailManager(),
                subtitleManager: SubtitleManagerProtocol = SubtitleManager(),
                analytics: AnalyticsServiceProtocol = AnalyticsService(),
                playerFactory: @escaping (Int) -> PlayerServiceProtocol = { _ in AVPlayerService() }) {
        self.mode = mode
        self.urls = urls
        self.thumbs = thumbs
        self.config = config
        self.preloader = preloader
        self.thumbnailManager = thumbnailManager
        self.subtitleManager = subtitleManager
        self.analytics = analytics
        self.playerFactory = playerFactory
        super.init()
        if !urls.isEmpty {
            if mode == .reel {
                self.preloadAround(index: 0)
                self.setCurrentPlayer(for: 0)
            } else { // ott (vod/live)
                self.loadSingle(index: 0)
            }
        }
    }
    
    deinit {
        cleanup()
    }
    
    func load(url: URL, thumbnailURL: URL? = nil, as mode: PlaybackMode = .ottVOD) {
        self.mode = mode
        self.urls = [url]
        self.thumbs = [thumbnailURL]
        cleanup()
        if mode == .reel {
            preloadAround(index: 0)
            setCurrentPlayer(for: 0)
        } else {
            loadSingle(index: 0)
        }
    }
    
    func load(urls: [URL], thumbnails: [URL?] = [], as mode: PlaybackMode = .reel) {
        self.mode = mode
        self.urls = urls
        self.thumbs = thumbnails
        cleanup()
        if mode == .reel {
            preloadAround(index: 0)
            setCurrentPlayer(for: 0)
        } else {
            loadSingle(index: 0)
        }
    }
    
    public func pause() {
        currentPlayer?.pause()
        isPlaying = false
    }
    
    public func play() {
        currentPlayer?.play()
        isPlaying = true
    }
    
    public func togglePlayPause() {
        isPlaying ? pause() : play()
    }
    /// Returns the AVPlayer object for the SwiftUI view to display.
    public func playerForUI(at index: Int) -> AVPlayer? {
        return playerPool[index]?.player
    }
    
    public func seek(to seconds: Double, completion: ((Bool) -> Void)? = nil) {
        let t = CMTime(seconds: seconds, preferredTimescale: 600)
        currentPlayerService()?.seek(to: t, toleranceBefore: .zero, toleranceAfter: .zero, completion: completion)
    }
    
    public func setRate(_ rate: Float) {
        currentPlayerService()?.rate = rate
        analytics.events.send(.speedChanged(rate: rate))
    }
    
    // Subtitle helpers
    public func availableSubtitleLanguages() -> [String] {
        return subtitleManager.availableLanguages.value
    }
    public func selectSubtitle(language: String?) {
        subtitleManager.selectSubtitle(language: language)
        analytics.events.send(.subtitleChanged(language: language))
    }
    public func disableSubtitles() {
        subtitleManager.disableSubtitles()
        analytics.events.send(.subtitleChanged(language: nil))
    }
    
    private func loadSingle(index: Int) {
        guard index >= 0, index < urls.count else { return }
        let urlToUse = maybeLLHLS(url: urls[index])
        // thumbnail
        if index < thumbs.count, let thumbURL = thumbs[index] ?? nil {
            loadThumbnail(from: thumbURL)
        }
        preloader.preloadAsset(url: urlToUse)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                if case .failure(let err) = completion {
                    print(err)
                    dump(err)
                    self?.analytics.events.send(.error(err, index: index))
                }
            } receiveValue: { [weak self] asset in
                guard let self = self else { return }
                let item = AVPlayerItem(asset: asset)
                item.preferredForwardBufferDuration = self.mode == .reel ? self.config.reelBufferSeconds : self.config.ottBufferSeconds
                let svc = self.playerFactory(index)
                svc.replaceCurrentItem(with: item)
                svc.automaticallyWaitsToMinimizeStalling = true
                self.playerPool[index] = svc
                self.currentPlayer = svc.player
                self.subtitleManager.loadSubtitles(for: item)
                self.attachItemObservers(for: index, item: item)
                self.attachTimeObserverIfNeeded(for: index)
                self.play()
            }.store(in: &cancellables)
    }
    private func maybeLLHLS(url: URL) -> URL {
        guard config.useLLHLSParam else { return url }
        if var comps = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            let key = config.llHLSQueryParam.components(separatedBy: "=").first ?? config.llHLSQueryParam
            if !(comps.queryItems?.contains(where: { $0.name == key }) ?? false) {
                let pair = config.llHLSQueryParam.split(separator: "=")
                if pair.count == 2 {
                    var items = comps.queryItems ?? []
                    items.append(URLQueryItem(name: String(pair[0]), value: String(pair[1])))
                    comps.queryItems = items
                    if let out = comps.url { return out }
                }
            }
        }
        return url
    }
    
    private func currentPlayerService() -> PlayerServiceProtocol? {
        return playerPool[currentIndex]
    }
    
    private func attachItemObservers(for index: Int, item: AVPlayerItem?) {
        guard let item = item else { return }
        item.publisher(for: \.status).receive(on: DispatchQueue.main).sink { [weak self] status in
            guard let self = self else { return }
            switch status {
            case .readyToPlay:
                self.analytics.events.send(.readyToPlay(index: self.mode == .reel ? index : nil))
                self.subtitleManager.loadSubtitles(for: item)
            case .failed:
                if let err = item.error { self.analytics.events.send(.error(err, index: self.mode == .reel ? index : nil)) }
            default: break
            }
        }.store(in: &cancellables)
        
        item.publisher(for: \.isPlaybackLikelyToKeepUp).receive(on: DispatchQueue.main).sink { [weak self] likely in
            guard let self = self else { return }
            self.isBuffering = !likely
            if !likely { self.analytics.events.send(.rebuffer(index: self.mode == .reel ? index : nil)) }
        }.store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime, object: item)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                self.analytics.events.send(.finished(index: self.mode == .reel ? index : nil))
            }.store(in: &cancellables)
    }
    
    private func attachTimeObserverIfNeeded(for index: Int) {
        guard timeObservers[index] == nil, let svc = playerPool[index], let player = svc.player else { return }
        
        let token = player.addPeriodicTimeObserver(forInterval: config.timeObserverInterval, queue: .main) { [weak self] time in
            guard let self = self else { return }
            self.currentTime = time
            if let dur = svc.currentItem?.duration { self.duration = dur }
            self.analytics.events.send(.timeUpdate(current: time.seconds, duration: self.duration.seconds, index: self.mode == .reel ? index : nil))
        }
        timeObservers[index] = (player, token)
    }
    
    private func loadThumbnail(from url: URL) {
        thumbnailManager.fetchRemoteThumbnail(url: url)
            .catch { _ in
                // fallback to extracting frame from video itself if thumbnail remote fails or not provided
                guard let firstURL = self.urls.first else {
                    return Fail<UIImage, Error>(error: URLError(.badURL)).eraseToAnyPublisher()
                }
                return self.thumbnailManager.fetchThumbnailFromVideo(url: firstURL, at: 0.5)
            }
            .receive(on: DispatchQueue.main)
            .sink { _ in } receiveValue: { [weak self] img in
                self?.thumbnail = img
            }.store(in: &cancellables)
    }
    
    private func cleanup() {
        for (i, svc) in playerPool {
            if let obs = timeObservers[i], obs.player === svc.player {
                svc.player?.removeTimeObserver(obs.token)
            }
            svc.pause()
        }
        playerPool.removeAll()
        timeObservers.removeAll()
        cancellables.forEach { $0.cancel() }
        cancellables.removeAll()
        thumbnail = nil
    }
    
    public func updateURLs(_ newURLs: [URL]) {
        let isInitialLoad = self.urls.isEmpty
        self.urls = newURLs
        
        if isInitialLoad && !newURLs.isEmpty {
            preloadAround(index: 0)
            setCurrentPlayer(for: 0)
        }
        
        // When new URLs are appended, ensure the pool/cache reflects the change.
        if !isInitialLoad && !newURLs.isEmpty {
            preloadAround(index: currentIndex)
            cleanupPool(around: currentIndex)
        }
    }
    
    /// Primary function to handle reel switching: loads, plays, preloads neighbors, and cleans up.
    public func playReel(at index: Int) {
        guard index >= 0, index < urls.count else { return }
        playerPool[currentIndex]?.pause()
        self.currentIndex = index
        setCurrentPlayer(for: index)
        preloadAround(index: index)
        cleanupPool(around: index)
        ensureSingleAudio(for: index)
    }
    
    public func stopReel(at index: Int) {
        guard index >= 0, let playerService = playerPool[index] else { return }
        
        playerService.pause()
        playerService.seek(to: .zero, toleranceBefore: .zero,toleranceAfter: .zero, completion: nil)
        
        if abs(index - self.currentIndex) > self.config.maxPoolDistance {
            playerService.replaceCurrentItem(with: nil)
        }
        
        if self.currentIndex == index {
            self.isPlaying = false
            self.currentPlayer = nil
        }
    }
    
    private func ensureSingleAudio(for index: Int) {
        for offset in -config.maxPoolDistance...config.maxPoolDistance {
            let i = index + offset
            guard i != index else { continue }
            guard let svc = playerPool[i] else { continue }
            svc.pause()
            svc.player?.rate = 0
        }
    }
    
    // MARK: - Private Logic (Pooling and Caching)
    /// Attempts to set the player for the given index, initializing it if necessary.
    private func setCurrentPlayer(for index: Int) {
        if let player = playerPool[index]?.player {
            self.currentPlayer = player
            self.currentPlayer?.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
            play()
        } else {
            self.currentPlayer = nil
            loadPlayer(at: index)
        }
    }
    
    /// Preloads and pools players for the current index and neighbors (i ± maxPoolDistance).
    private func preloadAround(index: Int) {
        for offset in -config.maxPoolDistance...config.maxPoolDistance {
            let i = index + offset
            guard i >= 0, i < urls.count else { continue }
            
            // If player is already pooled, skip.
            if playerPool[i] != nil { continue }
            loadPlayer(at: i)
        }
    }
    
    /// Fetches the asset (cache-aware) and creates/pools the AVPlayer.
    private func loadPlayer(at index: Int) {
        let url = maybeLLHLS(url: urls[index])
        
        preloader.preloadAsset(url: url) // Use the cache-aware preloader
            .receive(on: DispatchQueue.main)
            .sink { completion in
                if case .failure(let err) = completion {
                    print("ERROR loading asset for reel \(index): \(err.localizedDescription)")
                }
            } receiveValue: { [weak self] asset in
                guard let self = self else { return }
                
                let item = AVPlayerItem(asset: asset)
                item.preferredForwardBufferDuration = self.config.reelBufferSeconds // Set buffer duration
                
                let svc: PlayerServiceProtocol
                if let existingSvc = self.playerPool[index] {
                    svc = existingSvc
                    debugPrint("POOLING: Reusing existing service for index \(index)")
                } else {
                    let newSvc = self.playerFactory(index)
                    self.playerPool[index] = newSvc
                    svc = newSvc
                    debugPrint("POOLING: Created and stored new service for index \(index)")
                }
                
                svc.replaceCurrentItem(with: item)
                svc.player?.automaticallyWaitsToMinimizeStalling = true
                
                self.attachItemObservers(for: index, item: item)
                self.attachTimeObserverIfNeeded(for: index)
                
                if self.currentIndex == index {
                    self.currentPlayer = svc.player
                    svc.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero, completion: nil) // Reset playback position
                    self.play()
                    debugPrint("POOLING: Player \(index) activated and playing.")
                } else {
                    // Preloaded reel: just reset its playback state and pause
                    svc.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero, completion: nil)
                    svc.pause()
                    debugPrint("POOLING: Player \(index) loaded and paused for preloading.")
                }
            }.store(in: &cancellables)
    }
    
    /// Memory Management: Removes players and clears cache outside the defined pool distance.
    private func cleanupPool(around index: Int) {
        var indicesToRemove: [Int] = []
        for (i, _) in playerPool {
            if abs(i - index) > config.maxPoolDistance {
                indicesToRemove.append(i)
            }
        }
        
        for i in indicesToRemove {
            guard let player = playerPool[i] else { continue }
            
            player.pause()
            player.replaceCurrentItem(with: nil) // Release AVPlayerItem resources
            playerPool.removeValue(forKey: i)
            
            if i < urls.count {
                preloader.clearCachedAsset(for: urls[i])
            }
        }
    }
}

// MARK: - PIP Control
extension PlayerManager: AVPictureInPictureControllerDelegate {
      /// Prepares the PIP controller by associating it with the AVPlayerLayer provided by the UI.
      public func preparePIP(with playerLayer: AVPlayerLayer?) {
          // Tear down the old controller
          pipController?.delegate = nil
          pipController = nil

          guard let layer = playerLayer,
                AVPictureInPictureController.isPictureInPictureSupported() else {
              DispatchQueue.main.async {
                  self.isPipPossible = false
              }
              return
          }
          
          // Create new controller attached to the layer
          let controller = AVPictureInPictureController(playerLayer: layer)
          controller?.delegate = self
          // This setting allows the PIP icon to appear automatically in the player controls
          controller?.canStartPictureInPictureAutomaticallyFromInline = true
//          controller?.canStartPictureInPictureAutomaticallyFromInline = true
          
          self.pipController = controller
          self.isPipPossible = controller?.isPictureInPicturePossible ?? false
      }
      
      /// Public function to manually start/stop PIP, typically triggered by a button in the UI.
      public func togglePIP() {
          guard isPipPossible, let controller = pipController else { return }
          
          if controller.isPictureInPictureActive {
              controller.stopPictureInPicture()
          } else {
              controller.startPictureInPicture()
          }
      }
      
      // MARK: - AVPictureInPictureControllerDelegate
      
      func pictureInPictureControllerWillStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
          isPipActive = true
      }
      
      func pictureInPictureControllerDidStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
          isPipActive = false
      }
      
      func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler completionHandler: @escaping (Bool) -> Void) {
          // Since this is a scrolling feed, we usually just stop PIP.
          completionHandler(true)
      }
      
      func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, failedToStartPictureInPictureWithError error: Error) {
          print("PIP failed to start: \(error.localizedDescription)")
          analytics.events.send(.error(error, index: currentIndex))
      }
}
