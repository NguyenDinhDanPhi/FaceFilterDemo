//
//  CameraScreen.swift
//  FaceFilterKitDemo
//

import AVKit
import Foundation
import Photos
import SwiftUI
import UIKit
import FaceFilterKit

struct CameraScreen: View {

    @Environment(\.dismiss) private var dismiss
    @StateObject private var session = try! FaceFilterSession()
    @State private var activeFilters: Set<FaceFilterID> = []
    @State private var preview: MediaPreview?
    @State private var errorMessage: String?
    @State private var isBusy = false
    @State private var fps: Double = 0
    @State private var lastProcessedFrames = 0

    var body: some View {
        ZStack {
            FaceFilterCameraView(session: session)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                topBar
                Spacer()
                multiFaceToggle
                filters
                bottomBar
            }
            .padding(16)
        }
        .navigationBarHidden(true)
        .task {
            await prepareAndStart()
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                let count = session.pipelineMetrics.processedFrames
                fps = Double(max(0, count - lastProcessedFrames))
                lastProcessedFrames = count
            }
        }
        .task {
            for await event in session.recordingEvents {
                switch event {
                case let .finished(url, reason):
                    if reason != .stopped {
                        preview = .video(url)
                    }
                case let .failed(error):
                    errorMessage = error.message
                }
            }
        }
        .onDisappear {
            Task { await session.stop() }
        }
        .sheet(item: $preview) { media in
            MediaPreviewSheet(media: media)
        }
    }

    // MARK: - Overlay

    private var topBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                        .shadow(radius: 3)
                }

                Spacer()

                Text(debugText)
                    .font(.caption.monospacedDigit())
                    .multilineTextAlignment(.trailing)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.black.opacity(0.45)))
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundColor(.white)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.red.opacity(0.75)))
            } else if case let .failed(error) = session.state {
                HStack {
                    Text(error.message)
                        .font(.footnote)
                        .foregroundColor(.white)
                    Spacer()
                    Button("Thử lại") {
                        Task { await session.start() }
                    }
                    .font(.footnote.bold())
                    .foregroundColor(.white)
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.red.opacity(0.75)))
            }
        }
    }

    private var multiFaceToggle: some View {
        HStack {
            Text("Nhiều mặt")
                .font(.footnote)
                .foregroundColor(.white)
            Toggle("", isOn: Binding(
                get: { session.maximumFaces > 1 },
                set: { session.setMaximumFaces($0 ? 3 : 1) }
            ))
            .labelsHidden()
            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.black.opacity(0.4)))
    }

    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterButton(.glasses, title: "Kính")
                filterButton(.mustache, title: "Râu")
                filterButton("demo.hat", title: "Mũ")
                filterButton("demo.bunny-ears", title: "Tai thỏ")
            }
            .padding(.vertical, 2)
        }
    }

    private func filterButton(_ id: FaceFilterID, title: String) -> some View {
        let active = activeFilters.contains(id)
        return Button {
            if active {
                session.registry.deactivate(id)
                activeFilters.remove(id)
            } else {
                session.registry.activate(id)
                activeFilters.insert(id)
            }
        } label: {
            Text(title)
                .font(.footnote.bold())
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(active ? Color.accentColor : Color.black.opacity(0.45)))
                .foregroundColor(.white)
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 24) {
            Button {
                Task {
                    do {
                        try await session.switchCamera()
                    } catch {
                        errorMessage = error.localizedDescription
                    }
                }
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath.camera")
                    .font(.title2)
                    .foregroundColor(.white)
            }

            Button {
                Task { await capturePhoto() }
            } label: {
                Image(systemName: "circle")
                    .font(.system(size: 58))
                    .foregroundColor(.white)
            }
            .disabled(session.state != .running || isBusy)

            Button {
                Task { await toggleRecording() }
            } label: {
                Image(systemName: session.isRecording ? "stop.circle.fill" : "record.circle")
                    .font(.system(size: 40))
                    .foregroundColor(session.isRecording ? .red : .white)
            }
            .disabled(session.state != .running)
        }
        .padding(.vertical, 12)
    }

    private var debugText: String {
        let metrics = session.pipelineMetrics
        return String(
            format: "faces %d · %.0f fps · %@\nT %.1f · S %.1f · F %.1f · R %.1f ms",
            session.faceCount,
            fps,
            stateText,
            metrics.lastTrackingTime * 1000,
            metrics.lastSmoothingTime * 1000,
            metrics.lastFilterTime * 1000,
            metrics.lastRenderTime * 1000
        )
    }

    private var stateText: String {
        switch session.state {
        case .idle: return "idle"
        case .starting: return "starting"
        case .running: return session.isRecording ? "recording" : "running"
        case .interrupted: return "interrupted"
        case .failed: return "failed"
        }
    }

    // MARK: - Actions

    private func prepareAndStart() async {
        if !session.registry.contains("demo.hat") {
            try? session.registry.register(HatFilter())
        }
        if !session.registry.contains("demo.bunny-ears") {
            try? session.registry.register(BunnyEarsFilter())
        }

        if !ProcessInfo.processInfo.arguments.contains("-no-permission"),
           CameraAuthorization.cameraStatus == .notDetermined {
            _ = await CameraAuthorization.requestCamera()
        }
        if session.configuration.recordsAudio,
           CameraAuthorization.microphoneStatus == .notDetermined {
            _ = await CameraAuthorization.requestMicrophone()
        }
        await session.start()
    }

    private func capturePhoto() async {
        isBusy = true
        defer { isBusy = false }
        do {
            let cgImage = try await session.capturePhoto()
            preview = .photo(UIImage(cgImage: cgImage))
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func toggleRecording() async {
        do {
            if session.isRecording {
                let url = try await session.stopRecording()
                preview = .video(url)
            } else {
                let url = FileManager.default.temporaryDirectory
                    .appendingPathComponent("facefilter-\(UUID().uuidString).mp4")
                try await session.startRecording(to: url)
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

// MARK: - Media preview

enum MediaPreview: Identifiable {
    case photo(UIImage)
    case video(URL)

    var id: String {
        switch self {
        case let .photo(image): return "photo-\(ObjectIdentifier(image))"
        case let .video(url): return "video-\(url.path)"
        }
    }
}

private struct MediaPreviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    let media: MediaPreview

    var body: some View {
        NavigationView {
            Group {
                switch media {
                case let .photo(image):
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                case let .video(url):
                    VideoPlayer(player: AVPlayer(url: url))
                }
            }
            .navigationTitle("Xem lại")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Lưu") { save() }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        switch media {
        case let .photo(image):
            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
        case let .video(url):
            UISaveVideoAtPathToSavedPhotosAlbum(url.path, nil, nil, nil)
        }
    }
}
