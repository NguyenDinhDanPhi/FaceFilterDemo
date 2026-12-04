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

## Màn hình

- **Placement playground**: vẽ mặt giả bằng SwiftUI `Canvas`, hiện landmark,
  anchor và khung của layer do `StickerFilter` trả về. Kéo slider để kiểm tra
  `roll`, `width`, `offset`, `pivot`, `.cheeks` (2 khung đối xứng).

Các màn camera, ảnh tĩnh, custom filter và debug sẽ được thêm sau.
