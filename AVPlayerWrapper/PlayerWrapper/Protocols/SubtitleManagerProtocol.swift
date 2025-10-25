//
//  SubtitleManagerProtocol.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 17/10/25.
//


protocol SubtitleManagerProtocol {
    func loadSubtitles(for item: AVPlayerItem)
    func selectSubtitle(language: String)
}