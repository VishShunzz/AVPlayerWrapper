protocol AssetPreloaderProtocol {
    func preloadAsset(url: URL) -> AnyPublisher<AVURLAsset, Error>
}