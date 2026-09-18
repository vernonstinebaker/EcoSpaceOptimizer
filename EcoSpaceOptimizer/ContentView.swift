//
//  ContentView.swift
//  EcoSpaceOptimizer
//
//  Created by Vernon Stinebaker on 9/27/25.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var arViewModel = ARScannerViewModel()
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("EcoSpace Optimizer")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.green)

                Text("Scan your room to optimize your space")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                VStack(spacing: 16) {
                    NavigationLink(destination: ARScannerView(viewModel: arViewModel)) {
                        HStack {
                            Image(systemName: "camera.viewfinder")
                            Text("Start Room Scan")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    NavigationLink(destination: SuggestionsList()) {
                        HStack {
                            Image(systemName: "lightbulb.max.fill")
                            Text("View Suggestions")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.orange)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(.top, 20)
            }
            .padding()
        }
    }
}

#Preview {
    ContentView()
}
