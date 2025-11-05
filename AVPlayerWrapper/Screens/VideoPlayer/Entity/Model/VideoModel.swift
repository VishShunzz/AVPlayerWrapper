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
    let videoURL: String
    let color: Color 
}
