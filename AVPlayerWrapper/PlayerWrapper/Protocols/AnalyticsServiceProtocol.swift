
protocol AnalyticsServiceProtocol {
    var events: PassthroughSubject<PlaybackEvent, Never> { get }
}