import Foundation
import ImageIO
import PhotosUI
import UIKit
import UniformTypeIdentifiers

@MainActor
final class KakaAvatarUpload: NSObject, PHPickerViewControllerDelegate, UIAdaptivePresentationControllerDelegate {
    static let shared = KakaAvatarUpload()

    enum Failure: String, Error {
        case busy = "avatar-busy"
        case presentation = "avatar-presentation"
        case image = "avatar-image"
        case upload = "avatar-upload"
        case response = "avatar-response"
    }

    private var active = false
    private var selection: CheckedContinuation<[NSItemProvider], Never>?

    func pick(from presenter: UIViewController, session: UUID) async throws -> Data {
        guard !active else { throw Failure.busy }
        active = true
        defer { active = false }

        let account = try await KakaAccountStore.shared.remoteUserID(session: session)
        guard let jpeg = try await chooseJPEG(from: presenter, square: true) else { return Data("null".utf8) }
        let fileURL = try await storePhoto(jpeg, account: account, session: session)
        let change = try KakaRemoteClient.json(["icon": fileURL.absoluteString])
        _ = try await KakaAccountStore.shared.call(path: "/_v2/user/update", body: change, session: session)
        return try KakaRemoteClient.json(["portrait": fileURL.absoluteString])
    }

    func pickRoomCover(from presenter: UIViewController) async throws -> Data? {
        guard !active else { throw Failure.busy }
        active = true
        defer { active = false }
        return try await chooseJPEG(from: presenter, square: false)
    }

    func uploadRoomCover(_ jpeg: Data, session: UUID) async throws -> String {
        let account = try await KakaAccountStore.shared.remoteUserID(session: session)
        let address = try await storePhoto(jpeg, account: account, session: session)
        return address.absoluteString
    }

    func pickMomentPhotos(from presenter: UIViewController, limit: Int) async throws -> [NSItemProvider] {
        guard !active else { throw Failure.busy }
        guard (1...9).contains(limit), presenter.viewIfLoaded?.window != nil,
              !presenter.isBeingDismissed, !presenter.isBeingPresented,
              presenter.presentedViewController == nil else { throw Failure.presentation }
        active = true
        defer { active = false }
        return await select(from: presenter, limit: limit)
    }

    private func chooseJPEG(from presenter: UIViewController, square: Bool) async throws -> Data? {
        guard presenter.isViewLoaded, presenter.view.window != nil,
              !(presenter.isBeingDismissed || presenter.isBeingPresented),
              presenter.presentedViewController == nil else { throw Failure.presentation }
        guard let provider = await select(from: presenter, limit: 1).first else { return nil }
        try Task.checkCancellation()
        let jpeg = try await Self.image(from: provider, square: square)
        try Task.checkCancellation()
        return jpeg
    }

    private func storePhoto(_ jpeg: Data, account: Int64, session: UUID) async throws -> URL {
        try await storeMedia(jpeg, suffix: "jpg", contentType: "image/jpeg", limit: 4 * 1024 * 1024,
                             account: account, session: session)
    }

    func storeMedia(_ data: Data, suffix: String, contentType: String, limit: Int,
                    account: Int64, session: UUID, stillValid: () -> Bool = { true }) async throws -> URL {
        guard account > 0, !data.isEmpty, data.count <= limit,
              suffix.range(of: #"^[a-z0-9]{1,8}$"#, options: .regularExpression) != nil,
              contentType.range(of: #"^[a-z0-9]+/[a-z0-9.+-]+$"#, options: .regularExpression) != nil else { throw Failure.image }
        guard stillValid() else { throw CancellationError() }
        try Task.checkCancellation()
        let fileURL: URL
        do {
            fileURL = try await KakaAccountStore.shared.upload(data, suffix: suffix, contentType: contentType,
                                                                 account: account, session: session)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw Failure.upload
        }
        try Task.checkCancellation()
        guard try await KakaAccountStore.shared.remoteUserID(session: session) == account else { throw Failure.response }
        guard stillValid() else { throw CancellationError() }
        return fileURL
    }

    private func select(from presenter: UIViewController, limit: Int) async -> [NSItemProvider] {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = limit
        if limit > 1 { configuration.selection = .ordered }
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        return await withCheckedContinuation { continuation in
            selection = continuation
            presenter.present(picker, animated: true)
            picker.presentationController?.delegate = self
        }
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        let reply = selection
        selection = nil
        let providers = results.map(\.itemProvider)
        picker.dismiss(animated: true) { reply?.resume(returning: providers) }
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        let reply = selection
        selection = nil
        reply?.resume(returning: [])
    }

    static func image(from provider: NSItemProvider, square: Bool, maxSourceBytes: Int? = nil) async throws -> Data {
        guard let type = provider.registeredTypeIdentifiers.first(where: { UTType($0)?.conforms(to: .image) == true }) else {
            throw Failure.image
        }
        return try await withCheckedThrowingContinuation { reply in
            _ = provider.loadFileRepresentation(forTypeIdentifier: type) { url, error in
                guard error == nil, let url else {
                    reply.resume(throwing: Failure.image)
                    return
                }
                do {
                    if let maxSourceBytes {
                        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
                        guard values.isRegularFile == true, let size = values.fileSize, (1...maxSourceBytes).contains(size) else {
                            throw Failure.image
                        }
                    }
                    guard let source = CGImageSourceCreateWithURL(url as CFURL,
                        [kCGImageSourceShouldCache: false] as CFDictionary) else { throw Failure.image }
                    reply.resume(returning: try Self.photoJPEG(source, square: square, constrainDimensions: maxSourceBytes != nil))
                }
                catch { reply.resume(throwing: error) }
            }
        }
    }

    nonisolated static func photoJPEG(_ source: CGImageSource, square: Bool, constrainDimensions: Bool = false) throws -> Data {
        if constrainDimensions {
            guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                  let width = (properties[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue,
                  let height = (properties[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue,
                  (1...16_384).contains(width), (1...16_384).contains(height), width * height <= 80_000_000 else {
                throw Failure.image
            }
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1100,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { throw Failure.image }
        let outputImage: CGImage
        if square {
            let side = min(image.width, image.height, 800)
            guard side > 0 else { throw Failure.image }
            let crop = CGRect(x: CGFloat((image.width - side) / 2), y: CGFloat((image.height - side) / 2),
                              width: CGFloat(side), height: CGFloat(side))
            guard let cropped = image.cropping(to: crop) else { throw Failure.image }
            outputImage = cropped
        } else {
            outputImage = image
        }
        let bytes = NSMutableData()
        guard let output = CGImageDestinationCreateWithData(bytes as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil) else {
            throw Failure.image
        }
        // A fresh raster encode excludes source filenames, EXIF and location metadata.
        let quality = [kCGImageDestinationLossyCompressionQuality: 0.83] as CFDictionary
        CGImageDestinationAddImage(output, outputImage, quality)
        guard CGImageDestinationFinalize(output), bytes.length > 0, bytes.length <= 4 * 1024 * 1024 else { throw Failure.image }
        return bytes as Data
    }
}
