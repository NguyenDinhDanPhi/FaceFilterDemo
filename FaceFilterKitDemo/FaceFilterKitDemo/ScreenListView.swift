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
                        Text("Chọn ảnh, detect bằng Vision, vẽ landmark và pose")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("Vision")
            } footer: {
                Text("Các màn camera, custom filter và debug sẽ được thêm sau.")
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
