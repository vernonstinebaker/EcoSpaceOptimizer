//
//  ProgressHUDView.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftUI

struct ProgressHUDView: View {
    let progress: Double

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.3), lineWidth: 4)
                    .frame(width: 80, height: 80)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Color.blue, lineWidth: 4)
                    .frame(width: 80, height: 80)
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 2) {
                    Text("\(Int(progress * 100))%")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)

                    Text("Scanning...")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.8))
                }
            }
            .background(Color.black.opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: 16))

            Text("Move your device slowly around the room")
                .font(.subheadline)
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .background(Color.black.opacity(0.7))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .padding()
    }
}

#Preview {
    ZStack {
        Color.gray.opacity(0.3)
        ProgressHUDView(progress: 0.65)
    }
}