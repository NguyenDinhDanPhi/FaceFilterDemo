//
//  CustomFilters.swift
//  FaceFilterKitDemo
//

import Foundation
import FaceFilterKit

/// Filter viết bằng protocol, dùng asset mũ trong bundle demo.
struct HatFilter: FaceFilter {
    let id: FaceFilterID = "demo.hat"
    var displayName: String { "Mũ" }

    private let asset = FilterAsset.image(named: "hat", in: .main)
    var assets: [FilterAsset] { [asset] }

    func layers(for face: FaceObservation, in context: FilterContext) -> [FilterLayer] {
        StickerFilter.layers(for: face,
                             in: context,
                             asset: asset,
                             placement: .aboveHead.width(3.0).offset(dy: 1.15),
                             aspectRatio: 400.0 / 300.0)
    }
}

/// Tai thỏ khai báo bằng JSON trong bundle demo.
struct BunnyEarsFilter: FaceFilter {
    private let sticker: StickerFilter

    init() {
        if let url = Bundle.main.url(forResource: "bunny_ears", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let configuration = try? JSONDecoder().decode(StickerFilter.Configuration.self,
                                                          from: data) {
            sticker = StickerFilter(configuration: configuration)
        } else {
            sticker = StickerFilter(id: "demo.bunny-ears",
                                    image: "bunny_ears",
                                    placement: .aboveHead.width(3.0).offset(dy: 1.0),
                                    aspectRatio: 1.5)
        }
    }

    var id: FaceFilterID { sticker.id }
    var displayName: String { sticker.displayName }
    var assets: [FilterAsset] { sticker.assets }

    func layers(for face: FaceObservation, in context: FilterContext) -> [FilterLayer] {
        sticker.layers(for: face, in: context)
    }
}
