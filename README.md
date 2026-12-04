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
- **Camera – SwiftUI**: `FaceFilterCameraView`, đổi camera, bật kính/râu/mũ/tai
  thỏ, công tắc 1/nhiều mặt, chụp ảnh, quay video, xem lại và lưu vào Photos.
  HUD hiện face count, fps và ms của tracking/smoothing/filter/render.
- **Camera – UIKit**: preview và điều khiển viết bằng UIKit qua
  `makePreviewView()`.

Chạy thẳng một màn để test tự động:

```bash
xcrun simctl launch booted com.phi.FaceFilterKitDemo -playground
xcrun simctl launch booted com.phi.FaceFilterKitDemo -still
xcrun simctl launch booted com.phi.FaceFilterKitDemo -still -filters
xcrun simctl launch booted com.phi.FaceFilterKitDemo -camera
xcrun simctl launch booted com.phi.FaceFilterKitDemo -uikit-camera
```

Camera cần **máy thật**; simulator không có camera nên hai màn này báo lỗi và
hiện hướng dẫn. App đã khai báo `NSCameraUsageDescription` và
`NSPhotoLibraryAddUsageDescription`; video/ảnh lưu qua nút "Lưu".

Custom filter nằm trong `CustomFilters.swift`: `HatFilter` viết bằng protocol và
`BunnyEarsFilter` đọc JSON trong `Filters/`.

## Đo hiệu năng

HUD camera đọc `FaceFilterSession.pipelineMetrics` sau mỗi frame. Đo ngày
2026-12-04 trên **iPhone 11 (iPhone12,1), iOS 26.6.2**, build Debug, camera trước
1280×720 @ 30 fps, thời lượng video 34 giây:

| Thiết bị | Kịch bản | FPS | T | S | F | R |
|---|---|---|---|---|---|---|
| iPhone 11 | 1 mặt, 1–3 filter | 30–33 (TB 30,7) | 0,0* | 0,3–1,2 ms | 0,0–0,2 ms | 4,1–9,4 ms (TB 6,6) |
| iPhone 11 | 2 mặt, 3 filter | 30–32 (TB 30,7) | 0,0* | 0,4–1,1 ms | 0,1–0,3 ms | 6,6–10,2 ms (TB 8,6) |

- FPS là số frame xử lý được trong cửa sổ 1 giây của HUD; camera đặt 30 fps nên
  dao động 30–33 là bình thường.
- `T` = 0,0 vì HUD chỉ đo `submit` + `latestResult` trên pipeline queue, **không
  phải thời gian Vision detect**. Muốn đo Vision thật, dùng signpost
  `VisionDetect` trong Instruments.
- `S/F/R` là smoothing/filter/render của frame gần nhất.
- Có một outlier `R = 49,8 ms` lúc HUD nhảy lên 4 mặt (transition), không tính
  vào bảng.
- Build Debug; Release có thể nhanh hơn. **Chưa có số đo 60 fps**; iPhone 11 mới
  chạy camera 30 fps. Danh sách máy 60 fps (C7) vẫn để trống, cần build Release
  với `frameRate: 60` và đo lại trên máy thật.
- Simulator không có camera nên **không dùng số đo simulator để chốt C7**.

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
