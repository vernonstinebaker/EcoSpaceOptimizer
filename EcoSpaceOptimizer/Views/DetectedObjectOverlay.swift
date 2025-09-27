//
//  DetectedObjectOverlay.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftUI

struct DetectedObjectOverlay: View {
    let detectedObject: FurnitureDetectionService.DetectedObject
    let viewSize: CGSize

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                // Bounding box
                RoundedRectangle(cornerRadius: 4)
                    .stroke(detectedObject.isHighConfidence ? Color.green : Color.yellow, lineWidth: 2)
                    .frame(width: boundingBoxWidth, height: boundingBoxHeight)
                    .position(x: boundingBoxX, y: boundingBoxY)

                // Label background
                if detectedObject.isHighConfidence {
                    Text(detectedObject.displayName)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.8))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .position(x: labelX, y: labelY)
                }
            }
        }
    }

    private var boundingBoxWidth: CGFloat {
        detectedObject.boundingBox.width * viewSize.width
    }

    private var boundingBoxHeight: CGFloat {
        detectedObject.boundingBox.height * viewSize.height
    }

    private var boundingBoxX: CGFloat {
        detectedObject.boundingBox.midX * viewSize.width
    }

    private var boundingBoxY: CGFloat {
        (1 - detectedObject.boundingBox.midY) * viewSize.height
    }

    private var labelX: CGFloat {
        max(50, min(viewSize.width - 50, boundingBoxX))
    }

    private var labelY: CGFloat {
        max(20, boundingBoxY - 25)
    }
}

struct DetectedObjectsOverlay: View {
    let detectedObjects: [FurnitureDetectionService.DetectedObject]
    let viewSize: CGSize

    var body: some View {
        ZStack {
            ForEach(detectedObjects) { detectedObject in
                DetectedObjectOverlay(
                    detectedObject: detectedObject,
                    viewSize: viewSize
                )
            }
        }
    }
}

#Preview {
    ZStack {
        Color.gray.opacity(0.3)
        DetectedObjectOverlay(
            detectedObject: FurnitureDetectionService.DetectedObject(
                label: "chair",
                confidence: 0.85,
                boundingBox: CGRect(x: 0.2, y: 0.3, width: 0.3, height: 0.4),
                category: .chair
            ),
            viewSize: CGSize(width: 375, height: 667)
        )
    }
}