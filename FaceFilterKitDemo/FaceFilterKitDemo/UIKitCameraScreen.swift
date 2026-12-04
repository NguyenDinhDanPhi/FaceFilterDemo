//
//  UIKitCameraScreen.swift
//  FaceFilterKitDemo
//

import Combine
import SwiftUI
import UIKit
import FaceFilterKit

struct UIKitCameraScreen: UIViewControllerRepresentable {

    func makeUIViewController(context: Context) -> UIKitCameraViewController {
        UIKitCameraViewController()
    }

    func updateUIViewController(_ uiViewController: UIKitCameraViewController, context: Context) {}
}

final class UIKitCameraViewController: UIViewController {

    private let session = try! FaceFilterSession()
    private var preview: FaceFilterPreviewView!
    private let statusLabel = UILabel()
    private let captureButton = UIButton(type: .system)
    private let recordButton = UIButton(type: .system)
    private let switchButton = UIButton(type: .system)
    private var cancellable: AnyCancellable?
    private var isBusy = false

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "UIKit camera"
        view.backgroundColor = .black

        session.registry.setActive([.glasses, .mustache])

        preview = session.makePreviewView()
        preview.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(preview)

        statusLabel.textColor = .white
        statusLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        statusLabel.numberOfLines = 2
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        view.addSubview(statusLabel)

        configureButtons()
        NSLayoutConstraint.activate([
            preview.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            preview.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            preview.topAnchor.constraint(equalTo: view.topAnchor),
            preview.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            statusLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            statusLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),

            switchButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            switchButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -28),

            recordButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            recordButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),

            captureButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            captureButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])

        cancellable = session.objectWillChange.sink { [weak self] in
            DispatchQueue.main.async {
                self?.refresh()
            }
        }
        refresh()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Task {
            if !ProcessInfo.processInfo.arguments.contains("-no-permission"),
               CameraAuthorization.cameraStatus == .notDetermined {
                _ = await CameraAuthorization.requestCamera()
            }
            await session.start()
            refresh()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        Task { await session.stop() }
    }

    private func configureButtons() {
        let symbolConfiguration = UIImage.SymbolConfiguration(pointSize: 40, weight: .regular)

        captureButton.setImage(UIImage(systemName: "circle", withConfiguration: symbolConfiguration), for: .normal)
        captureButton.tintColor = .white
        captureButton.addTarget(self, action: #selector(capture), for: .touchUpInside)
        captureButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(captureButton)

        recordButton.setImage(UIImage(systemName: "record.circle", withConfiguration: symbolConfiguration), for: .normal)
        recordButton.tintColor = .white
        recordButton.addTarget(self, action: #selector(toggleRecording), for: .touchUpInside)
        recordButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(recordButton)

        switchButton.setImage(UIImage(systemName: "arrow.triangle.2.circlepath.camera"), for: .normal)
        switchButton.tintColor = .white
        switchButton.addTarget(self, action: #selector(switchCamera), for: .touchUpInside)
        switchButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(switchButton)
    }

    private func refresh() {
        let state: String
        switch session.state {
        case .idle: state = "idle"
        case .starting: state = "starting"
        case .running: state = session.isRecording ? "recording" : "running"
        case .interrupted: state = "interrupted"
        case let .failed(error): state = "failed: \(error.message)"
        }
        statusLabel.text = "\(state)\nfaces \(session.faceCount) · \(String(format: "%.1f", session.pipelineMetrics.lastFrameTime * 1000)) ms"

        let configuration = UIImage.SymbolConfiguration(pointSize: 40, weight: .regular)
        recordButton.setImage(
            UIImage(systemName: session.isRecording ? "stop.circle.fill" : "record.circle",
                    withConfiguration: configuration),
            for: .normal
        )
        recordButton.tintColor = session.isRecording ? .systemRed : .white
        captureButton.isEnabled = session.state == .running && !isBusy
        recordButton.isEnabled = session.state == .running
        switchButton.isEnabled = session.state == .running
    }

    @objc private func capture() {
        guard !isBusy else { return }
        isBusy = true
        refresh()
        Task {
            defer {
                isBusy = false
                refresh()
            }
            do {
                let cgImage = try await session.capturePhoto()
                UIImageWriteToSavedPhotosAlbum(UIImage(cgImage: cgImage), nil, nil, nil)
            } catch {
                show(error: error)
            }
        }
    }

    @objc private func toggleRecording() {
        Task {
            do {
                if session.isRecording {
                    let url = try await session.stopRecording()
                    UISaveVideoAtPathToSavedPhotosAlbum(url.path, nil, nil, nil)
                } else {
                    let url = FileManager.default.temporaryDirectory
                        .appendingPathComponent("facefilter-\(UUID().uuidString).mp4")
                    try await session.startRecording(to: url)
                }
                refresh()
            } catch {
                show(error: error)
            }
        }
    }

    @objc private func switchCamera() {
        Task {
            do {
                try await session.switchCamera()
                preview.isMirrored = session.cameraPosition == .front
                refresh()
            } catch {
                show(error: error)
            }
        }
    }

    private func show(error: Error) {
        let message = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        let alert = UIAlertController(title: "Lỗi", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
