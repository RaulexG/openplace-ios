import Foundation
import Supabase

@MainActor
final class SessionViewModel: ObservableObject {
    enum PantallaAutenticacion: Equatable {
        case iniciarSesion
        case registro
    }

    @Published var pantallaAutenticacion: PantallaAutenticacion = .iniciarSesion
    @Published var estaCargando = false
    @Published var mensajeError: String?
    @Published var mensajeAviso: String?
    @Published var usuarioActual: User?
    @Published var rolActual: UserRole?
    @Published var estaAutenticado = false
    @Published var perfilActual: Profile?

    private let supabase = SupabaseManager.shared.client

    init(cargarSesionInicial: Bool = true) {
        guard cargarSesionInicial else { return }

        Task {
            await obtenerSesionActual()
        }
    }

    func mostrarInicioSesion() {
        mensajeError = nil
        pantallaAutenticacion = .iniciarSesion
    }

    func mostrarRegistro() {
        mensajeError = nil
        pantallaAutenticacion = .registro
    }

    func iniciarSesion(correo: String, contrasena: String) async {
        estaCargando = true
        mensajeError = nil

        defer {
            estaCargando = false
        }

        do {
            try await supabase.auth.signIn(
                email: correo.trimmingCharacters(in: .whitespacesAndNewlines),
                password: contrasena
            )

            let sesion = try await supabase.auth.session
            usuarioActual = sesion.user
            estaAutenticado = true
            _ = await cargarPerfilActual(conReintentos: 4)
        } catch {
            limpiarSesion()
            mensajeError = "No se pudo iniciar sesion"
        }
    }

    func registrarse(correo: String, contrasena: String, nombreCompleto: String) async {
        estaCargando = true
        mensajeError = nil

        defer {
            estaCargando = false
        }

        do {
            try await supabase.auth.signUp(
                email: correo.trimmingCharacters(in: .whitespacesAndNewlines),
                password: contrasena,
                data: [
                    "full_name": .string(nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines))
                ]
            )

            pantallaAutenticacion = .iniciarSesion
            mensajeError = "Cuenta creada. Revisa tu correo para continuar."
        } catch {
            mensajeError = "No se pudo crear la cuenta"
        }
    }

    func cerrarSesion() async {
        estaCargando = true
        mensajeError = nil

        defer {
            estaCargando = false
        }

        do {
            try await supabase.auth.signOut()
            limpiarSesion()
        } catch {
            mensajeError = "No se pudo cerrar sesion"
        }
    }

    func obtenerSesionActual() async {
        estaCargando = true
        mensajeError = nil

        defer {
            estaCargando = false
        }

        do {
            let sesion = try await supabase.auth.session
            usuarioActual = sesion.user
            estaAutenticado = true
            _ = await cargarPerfilActual(conReintentos: 3)
        } catch {
            limpiarSesion()
        }
    }

    func cargarPerfilActual(conReintentos reintentos: Int = 0) async -> Bool {
        guard let usuarioActual else {
            perfilActual = nil
            rolActual = nil
            return false
        }

        for intento in 0...reintentos {
            do {
                let perfilSupabase: PerfilSupabase = try await supabase
                    .from("profiles")
                    .select("id, full_name, role, phone, avatar_url, created_at, updated_at")
                    .eq("id", value: usuarioActual.id.uuidString)
                    .single()
                    .execute()
                    .value

                let rol = UserRole(rawValue: perfilSupabase.role) ?? .customer
                perfilActual = Profile(
                    id: perfilSupabase.id,
                    fullName: nombreVisible(perfilSupabase.fullName, usuario: usuarioActual),
                    email: usuarioActual.email ?? "",
                    phone: perfilSupabase.phone,
                    avatarURL: perfilSupabase.avatarURL,
                    role: rol,
                    createdAt: fechaISO(perfilSupabase.createdAt) ?? .now,
                    updatedAt: fechaISO(perfilSupabase.updatedAt)
                )
                rolActual = rol
                return true
            } catch {
                if intento < reintentos {
                    try? await Task.sleep(for: .milliseconds(400))
                }
            }
        }

        let perfilTemporal = Profile(
            id: usuarioActual.id.uuidString,
            fullName: nombreSeguro(desde: usuarioActual),
            email: usuarioActual.email ?? "",
            phone: nil,
            avatarURL: nil,
            role: .customer,
            createdAt: .now,
            updatedAt: nil
        )

        perfilActual = perfilTemporal
        rolActual = perfilTemporal.role
        return false
    }

    func actualizarPerfil(nombre: String, telefono: String, imageData: Data? = nil) async -> Bool {
        guard let usuarioActual else {
            mensajeError = "Necesitas iniciar sesion"
            return false
        }

        estaCargando = true
        mensajeError = nil
        mensajeAviso = nil

        defer {
            estaCargando = false
        }

        do {
            var avatarURL: String? = perfilActual?.avatarURL
            if let imageData {
                LocalImageStore.shared.guardarAvatar(
                    usuarioId: usuarioActual.id.uuidString,
                    data: imageData
                )

                do {
                    avatarURL = try await SupabaseManager.shared.subirAvatar(
                        usuarioId: usuarioActual.id.uuidString,
                        data: imageData
                    )
                } catch {
                    let detalle = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                    mensajeAviso = "Se guardaron tus datos, pero la foto no pudo actualizarse. \(detalle)"
                }
            }

            try await SupabaseManager.shared.actualizarPerfil(
                usuarioId: usuarioActual.id.uuidString,
                nombre: nombre,
                telefono: telefono,
                avatarURL: avatarURL
            )

            let perfilRecargado = await cargarPerfilActual(conReintentos: 1)

            if !perfilRecargado {
                let nombreLimpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
                let telefonoLimpio = telefono.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
                let perfilPrevio = perfilActual

                perfilActual = Profile(
                    id: usuarioActual.id.uuidString,
                    fullName: nombreLimpio.isEmpty ? (perfilPrevio?.fullName ?? nombreSeguro(desde: usuarioActual)) : nombreLimpio,
                    email: usuarioActual.email ?? perfilPrevio?.email ?? "",
                    phone: telefonoLimpio,
                    avatarURL: avatarURL ?? perfilPrevio?.avatarURL,
                    role: perfilPrevio?.role ?? rolActual ?? .customer,
                    createdAt: perfilPrevio?.createdAt ?? .now,
                    updatedAt: Date()
                )
            }

            return true
        } catch {
            mensajeError = (error as? LocalizedError)?.errorDescription ?? "No se pudo guardar tu perfil"
            return false
        }
    }

    private func limpiarSesion() {
        usuarioActual = nil
        rolActual = nil
        perfilActual = nil
        estaAutenticado = false
        pantallaAutenticacion = .iniciarSesion
    }

    private func nombreSeguro(desde usuario: User) -> String {
        guard let correo = usuario.email, !correo.isEmpty else {
            return "Usuario OpenPlace"
        }

        return correo.components(separatedBy: "@").first?.capitalized ?? "Usuario OpenPlace"
    }

    private func nombreVisible(_ nombrePerfil: String?, usuario: User) -> String {
        let limpio = nombrePerfil?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return limpio.isEmpty ? nombreSeguro(desde: usuario) : limpio
    }

    private func fechaISO(_ valor: String?) -> Date? {
        guard let valor else { return nil }
        return ISO8601DateFormatter().date(from: valor)
    }
}

private struct PerfilSupabase: Decodable {
    let id: String
    let fullName: String?
    let role: String
    let phone: String?
    let avatarURL: String?
    let createdAt: String?
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case fullName = "full_name"
        case role
        case phone
        case avatarURL = "avatar_url"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}
