//
//  AssetPreloaderProtocol.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 17/10/25.
//

import Foundation
import AVFoundation
import Combine


/// Protocol to manage the underlying caching and asset loading process.
 protocol AssetPreloaderProtocol {
    func preloadAsset(url: URL) -> AnyPublisher<AVAsset, Error>
    func clearCachedAsset(for url: URL)
}

/// Simple in-memory asset cache implementation.
 final class AssetPreloader: AssetPreloaderProtocol {
    // The cache stores the fully loaded AVAsset objects in memory.
    private var assetCache: [URL: AVAsset] = [:]
     private let cacheQueue = DispatchQueue(label: "AssetCacheQueue")

    
    /// Loads or retrieves an AVAsset, using a unique URL key.
    func preloadAsset(url: URL) -> AnyPublisher<AVAsset, Error> {
        // Use the base URL for caching key, ignoring the unique query string added by the ViewModel.
        guard let baseURL = url.absoluteString.split(separator: "?").first,
              let cacheKey = URL(string: String(baseURL)) else {
            return Fail(error: URLError(.badURL)).eraseToAnyPublisher()
        }
        
        if let cachedAsset = assetCache[cacheKey] {
            debugPrint("CACHE HIT: Returning cached asset for \(cacheKey.lastPathComponent)")
            return Just(cachedAsset)
                .setFailureType(to: Error.self)
                .eraseToAnyPublisher()
        }
        
        return AVAsset.loadAsset(url: url) // Load from network
            .handleEvents(receiveOutput: { [weak self] asset in
                self?.cacheQueue.async {
                    self?.assetCache[cacheKey] = asset
                    debugPrint("CACHE WRITE: Stored asset for \(cacheKey.lastPathComponent)")
                }
            })
            .eraseToAnyPublisher()
    }
    
    ///  Clears a specific asset from the cache, freeing memory.
    func clearCachedAsset(for url: URL) {
        guard let baseURL = url.absoluteString.split(separator: "?").first,
              let cacheKey = URL(string: String(baseURL)) else { return }
        
        assetCache.removeValue(forKey: cacheKey)
        debugPrint("CACHE CLEANUP: Removed asset from cache for \(cacheKey.lastPathComponent).")
    }
}
