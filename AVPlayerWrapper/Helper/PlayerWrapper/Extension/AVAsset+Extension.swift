//
//  AVAsset+Extension.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 22/10/25.
//

import AVFoundation
import Combine

extension AVAsset {
    static func loadAsset(url: URL) -> Future<AVAsset, Error> {
        return Future { promise in
            let asset = AVURLAsset(url: url)
            let keys = ["playable", "duration"]
            asset.loadValuesAsynchronously(forKeys: keys) {
                var error: NSError? = nil

                for key in keys {
                    let status = asset.statusOfValue(forKey: key, error: &error)
                    if status == .failed || status == .cancelled {
                        promise(.failure(error ?? NSError(domain: "AVAssetError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to load key \(key)"])))
                        return
                    }
                }

                guard asset.isPlayable else {
                    promise(.failure(NSError(domain: "AVAssetError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Asset is not playable."])))
                    return
                }

                promise(.success(asset))
            }
        }
    }
}
