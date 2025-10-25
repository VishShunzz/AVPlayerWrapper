//
//  VideoModel.swift
//  AVPlayerWrapper
//
//  Created by Vishal on 20/10/25.
//

import Foundation
import SwiftUI

struct VideoModel: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let videoURL: String // Placeholder for a real video URL
    let color: Color // Used as a visual stand-in for the video
}
