//
//  PlacementPlaygroundView.swift
//  FaceFilterKitDemo
//

import Foundation
import SwiftUI
import FaceFilterKit
import FaceFilterTesting

struct PlacementPlaygroundView: View {

    private static let frameSize = CGSize(width: 720, height: 1000)
    private static let stickerAspectRatio: CGFloat = 1.3

    private static let anchors: [(String, FaceAnchor)] = [
        ("forehead", .forehead),
        ("eyes", .eyesCenter),
        ("nose", .noseTip),
        ("lip", .upperLip),
        ("mouth", .mouthCenter),
        ("chin", .chin),
    ]

    @State private var preset: StickerPreset = .aboveHead
    @State private var widthMultiplier: Double = 3.0
    @State private var offsetX: Double = 0
    @State private var offsetY: Double = 1.0
    @State private var pivot: PivotChoice = .preset
    @State private var rollDegrees: Double = 0
    @State private var yawDegrees: Double = 0
    @State private var yawPerspective: Bool = false
    @State private var mirrorsSecond: Bool = true
    @State private var faceX: Double = 0.5
    @State private var faceY: Double = 0.6
    @State private var eyeDistance: Double = 130

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                previewCanvas

                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(preset.title)
                            .font(.headline)
                        Text("\(layers.count) layer · width \(String(format: "%.2f", widthMultiplier))× eye distance")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button("Reset", action: resetAll)
                        .font(.subheadline)
                }

                controls
            }
            .padding(16)
        }
        .navigationTitle("Placement playground")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: preset) { newValue in
            applyDefaults(for: newValue)
        }
    }

    // MARK: - Canvas

    private var previewCanvas: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .color(Color(red: 0.07, green: 0.08, blue: 0.11)))

            let mapping = ViewMapping(frameSize: Self.frameSize,
                                      viewSize: size,
                                      mode: .fit)
            let frameRect = mapping.rect(CGRect(origin: .zero, size: Self.frameSize))
            context.stroke(Path(frameRect),
                           with: .color(.white.opacity(0.12)),
                           lineWidth: 1)

            let face = makeFace()
            drawFace(face, mapping: mapping, in: &context)
            drawLayers(layers, mapping: mapping, in: &context)
        }
        .frame(height: 480)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    private func drawFace(_ face: FaceObservation,
                          mapping: ViewMapping,
                          in context: inout GraphicsContext) {
        let headRect = mapping.rect(face.boundingBox)
        let head = Path(ellipseIn: headRect)
        context.fill(head, with: .color(Color(red: 0.25, green: 0.29, blue: 0.38).opacity(0.6)))
        context.stroke(head, with: .color(.white.opacity(0.28)), lineWidth: 1.5)

        // Mắt và con ngươi.
        for landmark in [FaceLandmark.leftPupil, .rightPupil] {
            guard let point = face.landmarks[landmark] else { continue }
            let center = mapping.point(point)
            let radius: CGFloat = 5
            context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                                width: radius * 2, height: radius * 2)),
                         with: .color(.white.opacity(0.95)))
            context.fill(Path(ellipseIn: CGRect(x: center.x - 2, y: center.y - 2,
                                                width: 4, height: 4)),
                         with: .color(.black))
        }

        // Nose, miệng, lông mày.
        var nose = Path()
        if let bridge = face.landmarks[.noseBase], let tip = face.landmarks[.noseTip] {
            nose.move(to: mapping.point(bridge))
            nose.addLine(to: mapping.point(tip))
        }
        context.stroke(nose, with: .color(.white.opacity(0.5)), lineWidth: 1.5)

        let lips = face.landmarks.region(FaceLandmark("outerLips"))
        if !lips.isEmpty {
            var mouth = Path()
            mouth.addLines(lips.map(mapping.point))
            mouth.closeSubpath()
            context.stroke(mouth, with: .color(.white.opacity(0.6)), lineWidth: 1.5)
        }

        for landmark in [FaceLandmark.leftEyebrow, .rightEyebrow] {
            guard let point = face.landmarks[landmark] else { continue }
            let center = mapping.point(point)
            var brow = Path()
            brow.move(to: CGPoint(x: center.x - 16, y: center.y))
            brow.addLine(to: CGPoint(x: center.x + 16, y: center.y))
            context.stroke(brow, with: .color(.white.opacity(0.6)), lineWidth: 2)
        }

        // Toàn bộ landmark.
        for (_, point) in face.landmarks.points {
            let mapped = mapping.point(point)
            let dot = CGRect(x: mapped.x - 1.8, y: mapped.y - 1.8, width: 3.6, height: 3.6)
            context.fill(Path(ellipseIn: dot), with: .color(Color.cyan.opacity(0.9)))
        }

        // Anchor.
        for (name, anchor) in Self.anchors {
            guard let point = anchor.point(on: face) else { continue }
            let mapped = mapping.point(point)
            var cross = Path()
            cross.move(to: CGPoint(x: mapped.x - 5, y: mapped.y))
            cross.addLine(to: CGPoint(x: mapped.x + 5, y: mapped.y))
            cross.move(to: CGPoint(x: mapped.x, y: mapped.y - 5))
            cross.addLine(to: CGPoint(x: mapped.x, y: mapped.y + 5))
            context.stroke(cross, with: .color(.green), lineWidth: 1.5)
            context.draw(Text(name)
                            .font(.system(size: 8, weight: .medium))
                            .foregroundColor(.green),
                         at: CGPoint(x: mapped.x, y: mapped.y - 8),
                         anchor: .bottom)
        }
    }

    private func drawLayers(_ layers: [FilterLayer],
                            mapping: ViewMapping,
                            in context: inout GraphicsContext) {
        for (index, layer) in layers.enumerated() {
            guard let transform = layer.transform else { continue }

            let center = mapping.point(transform.center)
            let size = mapping.size(CGSize(width: transform.size.width * transform.horizontalScale,
                                           height: transform.size.height))
            let color: Color = index == 0 ? .orange : .pink

            context.drawLayer { layerContext in
                layerContext.translateBy(x: center.x, y: center.y)
                layerContext.rotate(by: .radians(transform.rotation))

                let rect = CGRect(x: -size.width / 2,
                                  y: -size.height / 2,
                                  width: size.width,
                                  height: size.height)
                let path = Path(rect)
                layerContext.fill(path, with: .color(color.opacity(0.22)))
                layerContext.stroke(path, with: .color(color), lineWidth: 2)

                // Hướng "trước" của ảnh: ảnh mirror thì mũi tên chỉ sang trái.
                var marker = Path()
                marker.move(to: .zero)
                marker.addLine(to: CGPoint(x: size.width / 2 * (transform.mirrored ? -1 : 1), y: 0))
                layerContext.stroke(marker, with: .color(color.opacity(0.85)), lineWidth: 1)
                layerContext.fill(Path(ellipseIn: CGRect(x: -3, y: -3, width: 6, height: 6)),
                                  with: .color(color))
                layerContext.draw(Text("\(index + 1)")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(color),
                                  at: CGPoint(x: -size.width / 2 + 8, y: -size.height / 2 + 8))
            }
        }
    }

    // MARK: - Controls

    private var controls: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Sticker")
                .font(.headline)

            Picker("Preset", selection: $preset) {
                ForEach(StickerPreset.allCases) { preset in
                    Text(preset.title).tag(preset)
                }
            }
            .pickerStyle(.menu)

            sliderRow("Width (× eye distance)",
                      value: $widthMultiplier,
                      range: 0.2...5.0)

            sliderRow("Offset X (dx > 0 = phải)",
                      value: $offsetX,
                      range: -2...2)

            sliderRow("Offset Y (dy > 0 = lên)",
                      value: $offsetY,
                      range: -2...2)

            Picker("Pivot", selection: $pivot) {
                ForEach(PivotChoice.allCases) { choice in
                    Text(choice.title).tag(choice)
                }
            }
            .pickerStyle(.menu)

            Toggle("Yaw perspective", isOn: $yawPerspective)
            Toggle("Lật ngang layer thứ 2 (.cheeks)", isOn: $mirrorsSecond)

            Divider()

            Text("Khuôn mặt")
                .font(.headline)

            sliderRow("Roll (°, dương = kim đồng hồ)",
                      value: $rollDegrees,
                      range: -90...90,
                      format: "%.0f")

            sliderRow("Yaw (°)",
                      value: $yawDegrees,
                      range: -60...60,
                      format: "%.0f")

            sliderRow("Eye distance (px)",
                      value: $eyeDistance,
                      range: 40...220,
                      format: "%.0f")

            sliderRow("Vị trí X", value: $faceX, range: 0.25...0.75)
            sliderRow("Vị trí Y", value: $faceY, range: 0.2...0.8)

            Divider()

            HStack {
                Text("Layer center")
                    .font(.subheadline)
                Spacer()
                Text(centerReadout)
                    .font(.caption.monospacedDigit())
                    .foregroundColor(.secondary)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
    }

    private func sliderRow(_ title: String,
                           value: Binding<Double>,
                           range: ClosedRange<Double>,
                           format: String = "%.2f") -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                    .font(.subheadline)
                Spacer()
                Text(String(format: format, value.wrappedValue))
                    .font(.caption.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            Slider(value: value, in: range)
        }
    }

    private var centerReadout: String {
        guard let center = layers.first?.transform?.center else {
            return "—"
        }
        return String(format: "(%.0f, %.0f)", center.x, center.y)
    }

    // MARK: - Model

    private var face: FaceObservation {
        makeFace()
    }

    private var filterContext: FilterContext {
        FilterContext.fixture(frameSize: Self.frameSize, faces: [face])
    }

    private var layers: [FilterLayer] {
        StickerFilter(configuration: StickerFilter.Configuration(
            id: "demo.playground",
            asset: .image(named: "playground_sticker"),
            placement: makePlacement(),
            aspectRatio: Self.stickerAspectRatio
        ))
        .layers(for: face, in: filterContext)
    }

    private func makePlacement() -> StickerPlacement {
        var placement = preset.placement
        placement.width = .eyeDistance(CGFloat(widthMultiplier))
        placement.offset = CGVector(dx: offsetX, dy: offsetY)
        placement.pivot = pivot.point(fallback: preset.placement.pivot)
        placement.yawPerspective = yawPerspective
        placement.mirrorsSecond = mirrorsSecond
        placement.rotation = .followRoll
        return placement
    }

    private func makeFace() -> FaceObservation {
        let center = CGPoint(x: Self.frameSize.width * CGFloat(faceX),
                             y: Self.frameSize.height * CGFloat(faceY))
        let half = CGFloat(eyeDistance) / 2
        return FaceObservation.fixture(
            id: FaceID(1),
            leftPupil: CGPoint(x: center.x - half, y: center.y),
            rightPupil: CGPoint(x: center.x + half, y: center.y),
            roll: rollDegrees * Double.pi / 180,
            yaw: yawDegrees * Double.pi / 180,
            pitch: 0
        )
    }

    private func applyDefaults(for preset: StickerPreset) {
        let base = preset.placement
        widthMultiplier = Double(base.width.value)
        offsetX = Double(base.offset.dx)
        offsetY = Double(base.offset.dy)
        pivot = .preset
        yawPerspective = base.yawPerspective
        mirrorsSecond = base.mirrorsSecond
    }

    private func resetAll() {
        applyDefaults(for: preset)
        rollDegrees = 0
        yawDegrees = 0
        faceX = 0.5
        faceY = 0.6
        eyeDistance = 130
    }
}

// MARK: - Options

private enum StickerPreset: String, CaseIterable, Identifiable {
    case aboveHead
    case eyes
    case upperLip
    case nose
    case cheeks
    case chin

    var id: String { rawValue }

    var title: String {
        switch self {
        case .aboveHead: return "Trên đầu"
        case .eyes: return "Mắt / kính"
        case .upperLip: return "Môi trên"
        case .nose: return "Mũi"
        case .cheeks: return "Má (2 bên)"
        case .chin: return "Cằm"
        }
    }

    var placement: StickerPlacement {
        switch self {
        case .aboveHead: return .aboveHead
        case .eyes: return .eyes
        case .upperLip: return .upperLip
        case .nose: return .nose
        case .cheeks: return .cheeks
        case .chin: return .chin
        }
    }
}

private enum PivotChoice: String, CaseIterable, Identifiable {
    case preset
    case center
    case top
    case bottom
    case leading
    case trailing

    var id: String { rawValue }

    var title: String {
        switch self {
        case .preset: return "Theo preset"
        case .center: return "Tâm"
        case .top: return "Trên"
        case .bottom: return "Dưới"
        case .leading: return "Trái"
        case .trailing: return "Phải"
        }
    }

    func point(fallback: UnitPoint2D) -> UnitPoint2D {
        switch self {
        case .preset: return fallback
        case .center: return .center
        case .top: return .top
        case .bottom: return .bottom
        case .leading: return .leading
        case .trailing: return .trailing
        }
    }
}

struct PlacementPlaygroundView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            PlacementPlaygroundView()
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
