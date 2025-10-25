
protocol ThumbnailManagerProtocol {
    func fetchThumbnail(url: URL) -> AnyPublisher<UIImage, Error>
}