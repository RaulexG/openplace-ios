import Foundation
import UIKit

final class LocalImageStore: ObservableObject {
    static let shared = LocalImageStore()

    @Published private(set) var version = UUID()

    private init() {}

    @discardableResult
    func guardarAvatar(usuarioId: String, data: Data) -> Bool {
        guardar(data: data, en: rutaAvatar(usuarioId: usuarioId))
    }

    @discardableResult
    func guardarImagenNegocio(negocioId: String, data: Data) -> Bool {
        guardar(data: data, en: rutaNegocio(negocioId: negocioId))
    }

    func avatarLocal(usuarioId: String) -> UIImage? {
        UIImage(contentsOfFile: rutaAvatar(usuarioId: usuarioId).path)
    }

    func imagenNegocioLocal(negocioId: String) -> UIImage? {
        UIImage(contentsOfFile: rutaNegocio(negocioId: negocioId).path)
    }

    @discardableResult
    private func guardar(data: Data, en url: URL) -> Bool {
        let dataFinal = UIImage(data: data)?.jpegData(compressionQuality: 0.85) ?? data

        do {
            try FileManager.default.createDirectory(
                at: directorioBase,
                withIntermediateDirectories: true
            )
            try dataFinal.write(to: url, options: .atomic)
            Task { @MainActor in
                self.version = UUID()
            }
            return true
        } catch {
            return false
        }
    }

    private var directorioBase: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("OpenPlaceImages", isDirectory: true)
    }

    private func rutaAvatar(usuarioId: String) -> URL {
        directorioBase.appendingPathComponent("avatar_\(usuarioId).jpg")
    }

    private func rutaNegocio(negocioId: String) -> URL {
        directorioBase.appendingPathComponent("negocio_\(negocioId).jpg")
    }
}
