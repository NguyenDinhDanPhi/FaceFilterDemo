//
//  StillImageFixture.swift
//  FaceFilterKitDemo
//

import CoreGraphics
import Foundation
import FaceFilterKit

/// Landmark Vision đã tính sẵn cho ảnh mẫu.
///
/// Vision face landmarks không chạy được trên simulator, nên demo dùng dữ liệu
/// này cho ảnh mẫu trên simulator. Trên máy thật, app vẫn gọi Vision thật.
struct StillImageFixture: Decodable {

    struct Point: Decodable {
        let x: CGFloat
        let y: CGFloat

        var cgPoint: CGPoint { CGPoint(x: x, y: y) }
    }

    struct Rect: Decodable {
        let x: CGFloat
        let y: CGFloat
        let width: CGFloat
        let height: CGFloat

        var cgRect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
    }

    struct Face: Decodable {
        let boundingBox: Rect
        let pose: FacePose
        let confidence: Float
        let points: [String: Point]
        let regions: [String: [Point]]
    }

    let imageWidth: Int
    let imageHeight: Int
    let faces: [Face]

    var imageSize: CGSize {
        CGSize(width: imageWidth, height: imageHeight)
    }

    var observations: [FaceObservation] {
        faces.enumerated().map { index, face in
            let points = face.points.reduce(into: [FaceLandmark: CGPoint]()) { result, entry in
                result[FaceLandmark(rawValue: entry.key)] = entry.value.cgPoint
            }
            let regions = face.regions.reduce(into: [FaceLandmark: [CGPoint]]()) { result, entry in
                result[FaceLandmark(rawValue: entry.key)] = entry.value.map(\.cgPoint)
            }
            return FaceObservation(
                id: FaceID(rawValue: index + 1),
                boundingBox: face.boundingBox.cgRect,
                landmarks: FaceLandmarks(points: points, regions: regions),
                pose: face.pose,
                confidence: face.confidence,
                presence: 1,
                trackedDuration: 0
            )
        }
    }

    static func load(named name: String) -> StillImageFixture? {
        let url = Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "Samples")
            ?? Bundle.main.url(forResource: name, withExtension: "json")
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(StillImageFixture.self, from: data)
    }
}
