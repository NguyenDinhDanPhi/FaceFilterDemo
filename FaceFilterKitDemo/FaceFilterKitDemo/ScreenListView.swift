//
//  ScreenListView.swift
//  FaceFilterKitDemo
//

import SwiftUI

struct ScreenListView: View {
    var body: some View {
        List {
            Section {
                NavigationLink(destination: PlacementPlaygroundView()) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Placement playground")
                        Text("Mặt giả, landmark, anchor và khung sticker")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("Kiểm tra toán đặt sticker")
            }

            Section {
                NavigationLink(destination: StillImageView()) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Ảnh tĩnh – landmark")
                        Text("Detect, vẽ landmark và filter kính/râu")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("Vision")
            }

            Section {
                NavigationLink(destination: CameraScreen()) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Camera – SwiftUI")
                        Text("Live preview, filter, chụp ảnh và quay video")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                NavigationLink(destination: UIKitCameraScreen()) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Camera – UIKit")
                        Text("Preview và điều khiển viết bằng UIKit")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("Camera")
            } footer: {
                Text("Camera cần máy thật; trên simulator sẽ báo không có camera.")
                    .font(.footnote)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("FaceFilterKit Demo")
    }
}

struct ScreenListView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ScreenListView()
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
