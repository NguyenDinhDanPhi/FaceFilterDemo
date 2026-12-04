//
//  StillImageView.swift
//  FaceFilterKitDemo
//

import CoreImage
import CoreVideo
import Foundation
import PhotosUI
import SwiftUI
import UIKit
import FaceFilterKit

struct StillImageView: View {

    @State private var image: UIImage?
    @State private var faces: [FaceObservation] = []
    @State private var isDetecting = false
    @State private var errorMessage: String?
    @State private var showsPicker = false
    @State private var showsRegions = true
    @State private var analysisSize: CGSize = .zero
    @State private var isPrecomputed = false
    @State private var showsGlasses = false
    @State private var showsMustache = false
    @State private var filteredImage: UIImage?
    @State private var filterErrorMessage: String?
    @State private var saveMessage: String?
    @State private var renderer = CoreImageFilterRenderer()

    private static let ciContext = CIContext()
    private let provider = VisionFaceTrackingProvider()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                imageArea
                controls
                status
            }
            .padding(16)
        }
        .navigationTitle("Ảnh tĩnh – landmark")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showsPicker) {
            PhotoPicker(
                onPick: { picked in
                    showsPicker = false
                    loadPicked(picked)
                },
                onCancel: { showsPicker = false }
            )
        }
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("-filters") {
                showsGlasses = true
                showsMustache = true
            }
            if image == nil {
                loadSample(named: "sample_face_frontal")
            }
        }
        .onChange(of: showsGlasses) { _ in
            renderFiltered()
        }
        .onChange(of: showsMustache) { _ in
            renderFiltered()
        }
    }

    // MARK: - Image area

    private var imageArea: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.black.opacity(0.9))

            if let displayImage = filteredImage ?? image {
                Image(uiImage: displayImage)
                    .resizable()
                    .scaledToFit()

                Canvas { context, size in
                    guard analysisSize.width > 0, analysisSize.height > 0 else { return }
                    let mapping = ViewMapping(
                        frameSize: analysisSize,
                        viewSize: size,
                        mode: .fit
                    )
                    for face in faces {
                        draw(face, mapping: mapping, in: &context)
                    }
                }
                .allowsHitTesting(false)
            } else {
                Text("Chọn ảnh để detect")
                    .foregroundColor(.white.opacity(0.6))
            }

            if isDetecting {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .padding(14)
                    .background(Circle().fill(Color.black.opacity(0.55)))
            }
        }
        .frame(height: 460)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func draw(_ face: FaceObservation,
                      mapping: ViewMapping,
                      in context: inout GraphicsContext) {
        let box = mapping.rect(face.boundingBox)

        context.stroke(Path(box), with: .color(.yellow), lineWidth: 2)

        if showsRegions {
            for (name, points) in face.landmarks.regions {
                guard points.count > 1 else { continue }
                var path = Path()
                path.addLines(points.map(mapping.point))
                if name == .outerLips || name == .innerLips || name == .faceContour {
                    path.closeSubpath()
                }
                context.stroke(path, with: .color(.cyan.opacity(0.8)), lineWidth: 1)
            }
        }

        for (_, point) in face.landmarks.points {
            let mapped = mapping.point(point)
            let dot = CGRect(x: mapped.x - 2, y: mapped.y - 2, width: 4, height: 4)
            context.fill(Path(ellipseIn: dot), with: .color(.white))
        }

        let anchors: [(String, FaceAnchor)] = [
            ("forehead", .forehead),
            ("eyes", .eyesCenter),
            ("nose", .noseTip),
            ("lip", .upperLip),
            ("chin", .chin),
        ]
        for (name, anchor) in anchors {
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

        let info = String(
            format: "roll %.1f° · yaw %.1f° · pitch %.1f°",
            face.pose.roll * 180 / Double.pi,
            face.pose.yaw * 180 / Double.pi,
            face.pose.pitch * 180 / Double.pi
        )
        let textOrigin = CGPoint(x: box.minX + 6, y: max(box.minY - 20, 2))
        let textRect = CGRect(x: textOrigin.x - 4, y: textOrigin.y - 2, width: 230, height: 17)
        context.fill(Path(textRect), with: .color(.black.opacity(0.55)))
        context.draw(Text(info)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.yellow),
                     at: CGPoint(x: textOrigin.x, y: textOrigin.y + 6),
                     anchor: .leading)
    }

    // MARK: - Controls

    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    showsPicker = true
                } label: {
                    Label("Thư viện", systemImage: "photo.on.rectangle")
                }

                Button("Mẫu 1") {
                    loadSample(named: "sample_face_frontal")
                }

                Button("Mẫu 2") {
                    loadSample(named: "sample_face_turned")
                }
            }
            .buttonStyle(.bordered)

            Toggle("Vẽ vùng landmark", isOn: $showsRegions)

            Divider()

            Text("Filter")
                .font(.headline)

            Toggle("Kính", isOn: $showsGlasses)
            Toggle("Râu", isOn: $showsMustache)

            if let filterErrorMessage {
                Text(filterErrorMessage)
                    .font(.footnote)
                    .foregroundColor(.red)
            }

            Button {
                saveImage()
            } label: {
                Label("Lưu ảnh đã vẽ", systemImage: "square.and.arrow.down")
            }
            .buttonStyle(.bordered)
            .disabled(filteredImage == nil)
        }
    }

    private var status: some View {
        VStack(alignment: .leading, spacing: 6) {
            if isPrecomputed {
                Text("Dữ liệu landmark mẫu (Vision không chạy trên simulator). Chạy máy thật để detect ảnh bất kỳ.")
                    .font(.footnote)
                    .foregroundColor(.orange)
            }
            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundColor(.red)
            } else if let saveMessage {
                Text(saveMessage)
                    .font(.footnote)
                    .foregroundColor(.green)
            } else if isDetecting {
                Text("Đang detect…")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            } else if faces.isEmpty {
                Text("Không tìm thấy khuôn mặt.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            } else {
                ForEach(faces) { face in
                    Text(String(
                        format: "Mặt %d · roll %.1f° · yaw %.1f° · pitch %.1f° · eye distance %.0f px",
                        face.id.rawValue,
                        face.pose.roll * 180 / Double.pi,
                        face.pose.yaw * 180 / Double.pi,
                        face.pose.pitch * 180 / Double.pi,
                        face.eyeDistance
                    ))
                    .font(.footnote.monospacedDigit())
                }
            }
        }
    }

    // MARK: - Loading / detection

    private func loadSample(named name: String) {
        let url = Bundle.main.url(forResource: name, withExtension: "jpg", subdirectory: "Samples")
            ?? Bundle.main.url(forResource: name, withExtension: "jpg")
        guard let url, let data = try? Data(contentsOf: url), let image = UIImage(data: data) else {
            errorMessage = "Không tìm thấy ảnh mẫu \(name).jpg"
            return
        }

        self.image = image
        errorMessage = nil
        filterErrorMessage = nil
        saveMessage = nil
        filteredImage = nil
        faces = []
        isPrecomputed = false

        #if targetEnvironment(simulator)
        if applyPrecomputed(named: name) { return }
        #endif

        detect(image, sampleName: name)
    }

    private func loadPicked(_ image: UIImage) {
        self.image = image
        errorMessage = nil
        filterErrorMessage = nil
        saveMessage = nil
        filteredImage = nil
        faces = []
        isPrecomputed = false
        detect(image, sampleName: nil)
    }

    private func detect(_ image: UIImage, sampleName: String?) {
        guard let cgImage = preparedCGImage(from: image) else {
            errorMessage = "Không đọc được ảnh."
            return
        }

        analysisSize = CGSize(width: cgImage.width, height: cgImage.height)
        isDetecting = true
        Task {
            do {
                let detected = try await provider.detect(in: cgImage)
                self.faces = detected
                self.isDetecting = false
                self.renderFiltered()
            } catch {
                if let sampleName, self.applyPrecomputed(named: sampleName) {
                    return
                }
                #if targetEnvironment(simulator)
                self.errorMessage = "Vision landmark không chạy trên simulator. Chạy máy thật hoặc dùng ảnh mẫu."
                #else
                self.errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                #endif
                self.isDetecting = false
            }
        }
    }

    @discardableResult
    private func applyPrecomputed(named name: String) -> Bool {
        guard let fixture = StillImageFixture.load(named: name) else { return false }
        faces = fixture.observations
        analysisSize = fixture.imageSize
        isDetecting = false
        isPrecomputed = true
        errorMessage = nil
        renderFiltered()
        return true
    }

    // MARK: - Filter rendering

    private func renderFiltered() {
        filterErrorMessage = nil
        filteredImage = nil
        saveMessage = nil

        guard showsGlasses || showsMustache else { return }
        guard let image, !faces.isEmpty, analysisSize.width > 0, analysisSize.height > 0 else { return }
        guard let cgImage = preparedCGImage(from: image) else {
            filterErrorMessage = "Không đọc được ảnh để vẽ filter."
            return
        }

        let frameSize = CGSize(width: cgImage.width, height: cgImage.height)
        let context = FilterContext(frameSize: frameSize, faces: faces)
        var layers: [FilterLayer] = []

        if showsGlasses {
            let filter = GlassesFilter()
            for face in faces {
                layers.append(contentsOf: filter.layers(for: face, in: context))
            }
        }
        if showsMustache {
            let filter = MustacheFilter()
            for face in faces {
                layers.append(contentsOf: filter.layers(for: face, in: context))
            }
        }
        guard !layers.isEmpty else { return }

        guard let buffer = makePixelBuffer(from: cgImage) else {
            filterErrorMessage = "Không tạo được pixel buffer."
            return
        }

        do {
            let output = try renderer.render(layers, onto: VideoFrame(pixelBuffer: buffer, timestamp: .zero))
            let ciImage = CIImage(cvPixelBuffer: output.pixelBuffer)
            let rect = CGRect(origin: .zero, size: frameSize)
            guard let rendered = Self.ciContext.createCGImage(ciImage, from: rect) else {
                filterErrorMessage = "Không tạo được ảnh đã vẽ."
                return
            }
            filteredImage = UIImage(cgImage: rendered)
        } catch {
            filterErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func makePixelBuffer(from image: CGImage) -> CVPixelBuffer? {
        let width = image.width
        let height = image.height
        var buffer: CVPixelBuffer?
        let attributes: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true,
            kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary,
        ]
        guard CVPixelBufferCreate(kCFAllocatorDefault,
                                  width,
                                  height,
                                  kCVPixelFormatType_32BGRA,
                                  attributes as CFDictionary,
                                  &buffer) == kCVReturnSuccess,
              let buffer else {
            return nil
        }

        let ciImage = CIImage(cgImage: image)
        Self.ciContext.render(ciImage,
                              to: buffer,
                              bounds: ciImage.extent,
                              colorSpace: CGColorSpaceCreateDeviceRGB())
        return buffer
    }

    private func saveImage() {
        guard let imageToSave = filteredImage ?? image else { return }
        UIImageWriteToSavedPhotosAlbum(imageToSave, nil, nil, nil)
        saveMessage = "Đã gửi ảnh vào Photos."
    }

    /// Chuẩn hoá orientation và giới hạn cạnh dài để detect ảnh lớn nhanh hơn.
    private func preparedCGImage(from image: UIImage, maxDimension: CGFloat = 1600) -> CGImage? {
        let sourceSize = image.size
        guard sourceSize.width > 0, sourceSize.height > 0 else { return nil }

        let scale = min(1, maxDimension / max(sourceSize.width, sourceSize.height))
        let target = CGSize(width: floor(sourceSize.width * scale),
                            height: floor(sourceSize.height * scale))
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true

        let rendered = UIGraphicsImageRenderer(size: target, format: format).image { context in
            let cgContext = context.cgContext
            cgContext.setFillColor(UIColor.black.cgColor)
            cgContext.fill(CGRect(origin: .zero, size: target))
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return rendered.cgImage
    }
}

// MARK: - Photo picker

private struct PhotoPicker: UIViewControllerRepresentable {

    let onPick: (UIImage) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {

        private let parent: PhotoPicker

        init(_ parent: PhotoPicker) {
            self.parent = parent
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard let itemProvider = results.first?.itemProvider,
                  itemProvider.canLoadObject(ofClass: UIImage.self) else {
                parent.onCancel()
                return
            }

            itemProvider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
                DispatchQueue.main.async {
                    if let image = object as? UIImage {
                        self?.parent.onPick(image)
                    } else {
                        self?.parent.onCancel()
                    }
                }
            }
        }
    }
}

struct StillImageView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            StillImageView()
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
