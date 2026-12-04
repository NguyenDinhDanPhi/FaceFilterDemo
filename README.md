# FaceFilterKitDemo

Example app cho [FaceFilterKit](../../FaceFilterKit): xem và kiểm tra filter trực
tiếp trên iOS.

## Yêu cầu

- Xcode 16+ (project tạo bằng Xcode 26; deployment target iOS 15.0).
- Package `FaceFilterKit` nằm cùng cấp thư mục với repo demo:

```
FaceFilterKit/
├── FaceFilterKit/          # package
└── FaceFilterDemo/         # repo này
    └── FaceFilterKitDemo/
        └── FaceFilterKitDemo.xcodeproj
```

Project link local package bằng đường dẫn `../../FaceFilterKit`, nên **không di
chuyển hai thư mục** ra khỏi layout trên.

## Mở project

```bash
open FaceFilterKitDemo/FaceFilterKitDemo.xcodeproj
```

Xcode tự resolve local package khi mở project. App đã khai báo
`NSCameraUsageDescription` để sẵn sàng cho màn camera sau này.

> Một số máy có global gitignore bỏ qua `project.pbxproj`; repo demo đã thêm
> ngoại lệ trong `.gitignore` để file project được track.

> **Không mở `FaceFilterKit/Package.swift` trong một cửa sổ Xcode khác** khi demo
> đang mở. Xcode không cho cùng một local package được load bởi hai workspace
> ("already opened from another project or workspace"), và khi đó demo báo
> "Missing package product". Nếu gặp: đóng cửa sổ package (hoặc thoát Xcode),
> rồi mở lại `FaceFilterKitDemo.xcodeproj`.

## Màn hình

- **Placement playground**: vẽ mặt giả bằng SwiftUI `Canvas`, hiện landmark,
  anchor và khung của layer do `StickerFilter` trả về. Kéo slider để kiểm tra
  `roll`, `width`, `offset`, `pivot`, `.cheeks` (2 khung đối xứng).
- **Ảnh tĩnh – landmark**: chọn ảnh từ thư viện hoặc dùng ảnh mẫu, detect bằng
  `VisionFaceTrackingProvider.detect(in:)`, vẽ landmark, anchor, bounding box và
  roll/yaw/pitch. Bật kính/râu để vẽ bằng `CoreImageFilterRenderer`; nút lưu gửi
  ảnh đã vẽ vào Photos.

Chạy thẳng một màn để test tự động:

```bash
xcrun simctl launch booted com.phi.FaceFilterKitDemo -playground
xcrun simctl launch booted com.phi.FaceFilterKitDemo -still
xcrun simctl launch booted com.phi.FaceFilterKitDemo -still -filters
```

Các màn camera, custom filter và debug sẽ được thêm sau.

App đã khai báo `NSPhotoLibraryAddUsageDescription` cho nút lưu ảnh.

## Ảnh mẫu

`FaceFilterKitDemo/Samples/` có hai ảnh public domain:

- `sample_face_frontal.jpg`: official White House portrait of Barack Obama,
  photo by Pete Souza. Public domain (U.S. Government work).
  [Nguồn](https://commons.wikimedia.org/wiki/File:President_Barack_Obama.jpg)
- `sample_face_turned.jpg`: *Girl with a Pearl Earring*, Johannes Vermeer, 1665.
  Public domain; faithful reproduction of a 2D public-domain artwork.
  [Nguồn](https://commons.wikimedia.org/wiki/File:1665_Girl_with_a_Pearl_Earring.jpg)

Hai file `.json` đi kèm là landmark Vision đã tính sẵn trên macOS cho ảnh mẫu.
Lý do: **Vision face landmarks không chạy trên iOS Simulator** (Apple không hỗ
trợ inference trên simulator). Trên máy thật app luôn gọi Vision thật; trên
simulator, ảnh mẫu dùng dữ liệu có sẵn và UI ghi rõ. Ảnh tự chọn trên simulator
sẽ báo lỗi và hướng dẫn chạy máy thật.
