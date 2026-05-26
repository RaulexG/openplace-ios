import Foundation
import Supabase
import UIKit

enum OpenPlaceError: LocalizedError {
    case horarioOcupado
    case datosInvalidos
    case horarioDuplicado
    case horarioInvalido
    case subidaImagen(String?)

    var errorDescription: String? {
        switch self {
        case .horarioOcupado:
            return "Ese horario ya no esta disponible."
        case .datosInvalidos:
            return "Revisa los datos e intenta de nuevo."
        case .horarioDuplicado:
            return "Ya existe un horario para ese dia."
        case .horarioInvalido:
            return "La hora de cierre debe ser posterior a la de apertura."
        case let .subidaImagen(detalle):
            let mensaje = detalle?.lowercased() ?? ""
            if mensaje.contains("row-level security")
                || mensaje.contains("unauthorized")
                || mensaje.contains("permission")
                || mensaje.contains("forbidden") {
                return "No se pudo subir la imagen por ahora."
            }
            return "No se pudo actualizar la imagen."
        }
    }
}

final class SupabaseManager {
    static let shared = SupabaseManager()

    let client: SupabaseClient

    private let formateadorFechaServidor: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private let formateadorHoraServidor: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    private let formateadorFechaUI: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "d MMM yyyy"
        return formatter
    }()

    private let formateadorHoraUI: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "hh:mm a"
        return formatter
    }()

    private init() {
        client = SupabaseClient(
            supabaseURL: URL(string: "https://hnbptpxkqpojeyvwqmiz.supabase.co")!,
            supabaseKey: "sb_publishable_Pkc0q3ZU7tQoDLy4w6rkhQ_1_uKrkT4",
            options: SupabaseClientOptions(
                auth: SupabaseClientOptions.AuthOptions(
                    emitLocalSessionAsInitialSession: true
                )
            )
        )
    }

    func obtenerCategorias() async throws -> [Category] {
        let filas: [CategoriaFila] = try await client
            .from("categories")
            .select("id, name")
            .order("name", ascending: true)
            .execute()
            .value

        return filas.map {
            Category(
                id: $0.id,
                name: $0.name,
                icon: iconoParaCategoria($0.name)
            )
        }
    }

    func obtenerNegocios() async throws -> [BusinessModel] {
        let categorias = try await obtenerCategorias()
        let filas: [NegocioFila] = try await client
            .from("businesses")
            .select("id, owner_id, category_id, name, description, address, city, phone, image_url, is_active")
            .eq("is_active", value: true)
            .order("name", ascending: true)
            .execute()
            .value

        let categoriasPorId = Dictionary(uniqueKeysWithValues: categorias.map { ($0.id, $0.name) })

        return filas.map { negocio in
            BusinessModel(
                id: negocio.id,
                ownerId: negocio.ownerId ?? "",
                categoryId: negocio.categoryId,
                name: negocio.name,
                categoryName: categoriasPorId[negocio.categoryId] ?? "Servicio",
                city: negocio.city ?? "Sin ciudad",
                address: negocio.address ?? "Direccion no disponible",
                description: negocio.description ?? "Sin descripcion por ahora.",
                phone: negocio.phone ?? "Telefono no disponible",
                imageURL: negocio.imageURL,
                imageName: "",
                rating: 4.8,
                isActive: negocio.isActive
            )
        }
    }

    func obtenerNegocioDelPropietario(propietarioId: String) async throws -> BusinessModel? {
        let categorias = try await obtenerCategorias()
        let filas: [NegocioFila] = try await client
            .from("businesses")
            .select("id, owner_id, category_id, name, description, address, city, phone, image_url, is_active")
            .eq("owner_id", value: propietarioId)
            .limit(1)
            .execute()
            .value

        guard let negocio = filas.first else {
            return nil
        }

        let categoriasPorId = Dictionary(uniqueKeysWithValues: categorias.map { ($0.id, $0.name) })

        return BusinessModel(
            id: negocio.id,
            ownerId: negocio.ownerId ?? "",
            categoryId: negocio.categoryId,
            name: negocio.name,
            categoryName: categoriasPorId[negocio.categoryId] ?? "Servicio",
            city: negocio.city ?? "Sin ciudad",
            address: negocio.address ?? "Direccion no disponible",
            description: negocio.description ?? "Sin descripcion por ahora.",
            phone: negocio.phone ?? "Telefono no disponible",
            imageURL: negocio.imageURL,
            imageName: "",
            rating: 4.8,
            isActive: negocio.isActive
        )
    }

    func obtenerServicios(negocioId: String) async throws -> [BusinessService] {
        let filas: [ServicioFila] = try await client
            .from("business_services")
            .select("id, business_id, name, duration_minutes, price, is_active, created_at, updated_at")
            .eq("business_id", value: negocioId)
            .order("name", ascending: true)
            .execute()
            .value

        return filas.map {
            BusinessService(
                id: $0.id,
                businessId: $0.businessId,
                name: $0.name,
                durationMinutes: $0.durationMinutes,
                price: $0.price,
                isActive: $0.isActive,
                createdAt: fechaISO($0.createdAt),
                updatedAt: fechaISO($0.updatedAt)
            )
        }
    }

    func obtenerHorarios(negocioId: String) async throws -> [BusinessHour] {
        let filas: [HorarioFila] = try await client
            .from("business_hours")
            .select("id, business_id, day_of_week, opens_at, closes_at, is_available, created_at, updated_at")
            .eq("business_id", value: negocioId)
            .order("day_of_week", ascending: true)
            .execute()
            .value

        return filas.map {
            BusinessHour(
                id: $0.id,
                businessId: $0.businessId,
                dayOfWeek: $0.dayOfWeek,
                openTime: textoHora($0.opensAt) ?? "-",
                closeTime: textoHora($0.closesAt) ?? "-",
                isAvailable: $0.isAvailable,
                createdAt: fechaISO($0.createdAt),
                updatedAt: fechaISO($0.updatedAt)
            )
        }
    }

    func obtenerCitasCliente(clienteId: String) async throws -> [AppointmentModel] {
        let filas: [CitaConRelacionesFila] = try await client
            .from("appointments")
            .select("""
                id,
                customer_id,
                business_id,
                service_id,
                appointment_date,
                appointment_time,
                status,
                created_at,
                updated_at,
                businesses(name),
                business_services(name)
            """)
            .eq("customer_id", value: clienteId)
            .order("appointment_date", ascending: false)
            .order("appointment_time", ascending: false)
            .execute()
            .value

        return filas.compactMap { cita in
            guard
                let fecha = fechaServidor(cita.appointmentDate),
                let fechaHora = fechaHoraServidor(fecha: cita.appointmentDate, hora: cita.appointmentTime)
            else { return nil }

            return AppointmentModel(
                id: cita.id,
                customerId: cita.customerId,
                businessId: cita.businessId,
                serviceId: cita.serviceId,
                businessName: cita.business?.name ?? "Negocio",
                serviceName: cita.service?.name ?? "Servicio",
                customerName: nil,
                appointmentDate: fechaHora,
                dateText: formateadorFechaUI.string(from: fecha),
                timeText: textoHora(cita.appointmentTime) ?? "-",
                status: AppointmentStatus(rawValue: cita.status) ?? .pending,
                createdAt: fechaISO(cita.createdAt),
                updatedAt: fechaISO(cita.updatedAt)
            )
        }
    }

    func obtenerCitasNegocio(negocioId: String) async throws -> [AppointmentModel] {
        let filas: [CitaFila] = try await client
            .from("appointments")
            .select("id, customer_id, business_id, service_id, appointment_date, appointment_time, status, created_at, updated_at")
            .eq("business_id", value: negocioId)
            .order("appointment_date", ascending: true)
            .order("appointment_time", ascending: true)
            .execute()
            .value

        let servicios = try await obtenerServicios(negocioId: negocioId)
        let serviciosPorId = Dictionary(uniqueKeysWithValues: servicios.map { ($0.id, $0.name) })
        let clientes = (try? await obtenerPerfilesPorIds(Array(Set(filas.map(\.customerId))))) ?? []
        let clientesPorId = Dictionary(uniqueKeysWithValues: clientes.map { ($0.id, $0) })

        return filas.compactMap { cita in
            guard
                let fecha = fechaServidor(cita.appointmentDate),
                let fechaHora = fechaHoraServidor(fecha: cita.appointmentDate, hora: cita.appointmentTime)
            else { return nil }

            return AppointmentModel(
                id: cita.id,
                customerId: cita.customerId,
                businessId: cita.businessId,
                serviceId: cita.serviceId,
                businessName: "Tu negocio",
                serviceName: serviciosPorId[cita.serviceId] ?? "Servicio",
                customerName: clientesPorId[cita.customerId]?.fullName ?? "Cliente reservado",
                appointmentDate: fechaHora,
                dateText: formateadorFechaUI.string(from: fecha),
                timeText: textoHora(cita.appointmentTime) ?? "-",
                status: AppointmentStatus(rawValue: cita.status) ?? .pending,
                createdAt: fechaISO(cita.createdAt),
                updatedAt: fechaISO(cita.updatedAt)
            )
        }
    }

    func obtenerHorasOcupadas(negocioId: String, fecha: Date) async throws -> Set<String> {
        let filas: [HorarioOcupadoFila] = try await client
            .from("appointments")
            .select("appointment_time")
            .eq("business_id", value: negocioId)
            .eq("appointment_date", value: formateadorFechaServidor.string(from: fecha))
            .neq("status", value: AppointmentStatus.cancelled.rawValue)
            .execute()
            .value

        return Set(filas.compactMap { textoHora($0.appointmentTime) })
    }

    func obtenerHorasBloqueadas(
        negocioId: String,
        fecha: Date,
        duracionMinutos: Int,
        candidatas: [String]
    ) async throws -> Set<String> {
        guard !candidatas.isEmpty else { return [] }

        let filas: [CitaOcupadaConServicioFila] = try await client
            .from("appointments")
            .select("appointment_time, service_id")
            .eq("business_id", value: negocioId)
            .eq("appointment_date", value: formateadorFechaServidor.string(from: fecha))
            .neq("status", value: AppointmentStatus.cancelled.rawValue)
            .execute()
            .value

        let servicios = try await obtenerServicios(negocioId: negocioId)
        let duracionesPorServicio = Dictionary(uniqueKeysWithValues: servicios.map { ($0.id, $0.durationMinutes) })

        let citasExistentes = filas.compactMap { fila -> (String, Int)? in
            guard let hora = textoHora(fila.appointmentTime) else { return nil }
            return (hora, duracionesPorServicio[fila.serviceId] ?? 30)
        }

        return Set(candidatas.filter { candidata in
            citasExistentes.contains { existente in
                hayTraslape(
                    inicioA: candidata,
                    duracionA: duracionMinutos,
                    inicioB: existente.0,
                    duracionB: existente.1
                )
            }
        })
    }

    func crearCita(customerId: String, businessId: String, serviceId: String, fecha: Date) async throws -> String {
        guard fecha > Date() else {
            throw OpenPlaceError.datosInvalidos
        }

        let servicios = try await obtenerServicios(negocioId: businessId)
        let duracionServicio = servicios.first(where: { $0.id == serviceId })?.durationMinutes ?? 30
        let horaSolicitada = textoHora(formateadorHoraServidor.string(from: fecha)) ?? formateadorHoraUI.string(from: fecha)
        let bloqueadas = try await obtenerHorasBloqueadas(
            negocioId: businessId,
            fecha: fecha,
            duracionMinutos: duracionServicio,
            candidatas: [horaSolicitada]
        )

        if bloqueadas.contains(horaSolicitada) {
            throw OpenPlaceError.horarioOcupado
        }

        let cita = NuevaCita(
            customerId: customerId,
            businessId: businessId,
            serviceId: serviceId,
            appointmentDate: formateadorFechaServidor.string(from: fecha),
            appointmentTime: formateadorHoraServidor.string(from: fecha),
            status: AppointmentStatus.pending.rawValue
        )

        do {
            let citaCreada: CitaCreadaFila = try await client
                .from("appointments")
                .insert(cita)
                .select("id")
                .single()
                .execute()
                .value

            return citaCreada.id
        } catch {
            throw traducirError(error)
        }
    }

    func actualizarEstadoCita(citaId: String, estado: AppointmentStatus) async throws {
        do {
            try await client
                .from("appointments")
                .update(["status": estado.rawValue])
                .eq("id", value: citaId)
                .execute()
        } catch {
            throw traducirError(error)
        }
    }

    func actualizarPerfil(usuarioId: String, nombre: String, telefono: String, avatarURL: String?) async throws {
        let actualizacion = ActualizacionPerfil(
            fullName: nombre.trimmingCharacters(in: .whitespacesAndNewlines),
            phone: telefono.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty,
            avatarURL: avatarURL
        )

        do {
            try await client
                .from("profiles")
                .update(actualizacion)
                .eq("id", value: usuarioId)
                .execute()
        } catch {
            throw traducirError(error)
        }
    }

    func actualizarNegocio(_ negocio: BusinessModel) async throws {
        let actualizacion = ActualizacionNegocio(
            categoryId: negocio.categoryId,
            name: negocio.name,
            description: negocio.description,
            address: negocio.address,
            city: negocio.city,
            phone: negocio.phone,
            imageURL: negocio.imageURL,
            isActive: negocio.isActive
        )

        try await client
            .from("businesses")
            .update(actualizacion)
            .eq("id", value: negocio.id)
            .execute()
    }

    func guardarServicio(
        negocioId: String,
        servicioId: String?,
        nombre: String,
        duracion: Int,
        precio: Double,
        estaActivo: Bool
    ) async throws {
        let payload = ServicioPayload(
            businessId: negocioId,
            name: nombre.trimmingCharacters(in: .whitespacesAndNewlines),
            durationMinutes: duracion,
            price: precio,
            isActive: estaActivo
        )

        do {
            if let servicioId {
                try await client
                    .from("business_services")
                    .update(payload)
                    .eq("id", value: servicioId)
                    .execute()
            } else {
                try await client
                    .from("business_services")
                    .insert(payload)
                    .execute()
            }
        } catch {
            throw traducirError(error)
        }
    }

    func guardarHorario(
        negocioId: String,
        horarioId: String?,
        dia: Int,
        apertura: String,
        cierre: String,
        estaDisponible: Bool
    ) async throws {
        let payload = HorarioPayload(
            businessId: negocioId,
            dayOfWeek: dia,
            opensAt: hora24(apertura) ?? "09:00:00",
            closesAt: hora24(cierre) ?? "18:00:00",
            isAvailable: estaDisponible
        )

        do {
            if let horarioId {
                try await client
                    .from("business_hours")
                    .update(payload)
                    .eq("id", value: horarioId)
                    .execute()
            } else {
                try await client
                    .from("business_hours")
                    .insert(payload)
                    .execute()
            }
        } catch {
            throw traducirError(error)
        }
    }

    func subirAvatar(usuarioId: String, data: Data) async throws -> String {
        let ruta = "\(usuarioId)/avatar.jpg"
        let dataFinal = UIImage(data: data)?.jpegData(compressionQuality: 0.85) ?? data
        let version = Int(Date().timeIntervalSince1970)

        do {
            try await client.storage
                .from("avatares")
                .upload(
                    ruta,
                    data: dataFinal,
                    options: FileOptions(
                        cacheControl: "3600",
                        contentType: "image/jpeg",
                        upsert: true
                    )
                )
        } catch {
            throw OpenPlaceError.subidaImagen(error.localizedDescription)
        }

        return "https://hnbptpxkqpojeyvwqmiz.supabase.co/storage/v1/object/public/avatares/\(ruta)?v=\(version)"
    }

    func subirImagenNegocio(negocioId: String, data: Data) async throws -> String {
        let ruta = "\(negocioId)/principal.jpg"
        let dataFinal = UIImage(data: data)?.jpegData(compressionQuality: 0.85) ?? data
        let version = Int(Date().timeIntervalSince1970)

        do {
            try await client.storage
                .from("negocios")
                .upload(
                    ruta,
                    data: dataFinal,
                    options: FileOptions(
                        cacheControl: "3600",
                        contentType: "image/jpeg",
                        upsert: true
                    )
                )
        } catch {
            throw OpenPlaceError.subidaImagen(error.localizedDescription)
        }

        return "https://hnbptpxkqpojeyvwqmiz.supabase.co/storage/v1/object/public/negocios/\(ruta)?v=\(version)"
    }

    func iconoParaCategoria(_ nombre: String) -> String {
        let texto = nombre.lowercased()
        if texto.contains("barber") { return "scissors" }
        if texto.contains("clin") || texto.contains("consult") { return "cross.case" }
        if texto.contains("spa") { return "drop" }
        if texto.contains("estet") { return "sparkles" }
        if texto.contains("taller") { return "wrench.and.screwdriver" }
        return "bag"
    }

    private func fechaServidor(_ valor: String?) -> Date? {
        guard let valor else { return nil }
        return formateadorFechaServidor.date(from: valor)
    }

    private func fechaISO(_ valor: String?) -> Date? {
        guard let valor else { return nil }
        return ISO8601DateFormatter().date(from: valor)
    }

    private func textoHora(_ valor: String?) -> String? {
        guard let valor, let fecha = formateadorHoraServidor.date(from: valor) else { return nil }
        return formateadorHoraUI.string(from: fecha)
    }

    private func hora24(_ valor: String) -> String? {
        guard let fecha = formateadorHoraUI.date(from: valor) else { return nil }
        return formateadorHoraServidor.string(from: fecha)
    }

    private func fechaHoraServidor(fecha: String?, hora: String?) -> Date? {
        guard
            let fecha,
            let hora,
            let fechaBase = formateadorFechaServidor.date(from: fecha),
            let horaBase = formateadorHoraServidor.date(from: hora)
        else {
            return nil
        }

        let calendario = Calendar.current
        let componentesHora = calendario.dateComponents([.hour, .minute, .second], from: horaBase)

        return calendario.date(
            bySettingHour: componentesHora.hour ?? 0,
            minute: componentesHora.minute ?? 0,
            second: componentesHora.second ?? 0,
            of: fechaBase
        )
    }

    private func hayTraslape(
        inicioA: String,
        duracionA: Int,
        inicioB: String,
        duracionB: Int
    ) -> Bool {
        guard
            let rangoA = rangoHora(inicio: inicioA, duracion: duracionA),
            let rangoB = rangoHora(inicio: inicioB, duracion: duracionB)
        else {
            return false
        }

        return rangoA.inicio < rangoB.fin && rangoA.fin > rangoB.inicio
    }

    private func rangoHora(inicio: String, duracion: Int) -> (inicio: Date, fin: Date)? {
        guard let inicioFecha = formateadorHoraUI.date(from: inicio) else { return nil }
        let finFecha = Calendar.current.date(byAdding: .minute, value: duracion, to: inicioFecha) ?? inicioFecha
        return (inicioFecha, finFecha)
    }

    private func obtenerPerfilesPorIds(_ ids: [String]) async throws -> [Profile] {
        guard !ids.isEmpty else { return [] }

        let filas: [PerfilFila] = try await client
            .from("profiles")
            .select("id, full_name, role, phone, avatar_url, created_at, updated_at")
            .in("id", values: ids)
            .execute()
            .value

        return filas.map {
            Profile(
                id: $0.id,
                fullName: $0.fullName?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty ?? "Cliente OpenPlace",
                email: "",
                phone: $0.phone,
                avatarURL: $0.avatarURL,
                role: UserRole(rawValue: $0.role ?? "") ?? .customer,
                createdAt: fechaISO($0.createdAt) ?? .now,
                updatedAt: fechaISO($0.updatedAt)
            )
        }
    }

    private func traducirError(_ error: Error) -> Error {
        let mensaje = error.localizedDescription.lowercased()

        if mensaje.contains("duplicate") || mensaje.contains("unique") {
            if mensaje.contains("appointment") || mensaje.contains("slot") {
                return OpenPlaceError.horarioOcupado
            }
            if mensaje.contains("business_hours") || mensaje.contains("day") {
                return OpenPlaceError.horarioDuplicado
            }
        }

        if mensaje.contains("opens_at") || mensaje.contains("closes_at") {
            return OpenPlaceError.horarioInvalido
        }

        return error
    }
}

private struct CategoriaFila: Decodable {
    let id: String
    let name: String
}

private struct NegocioFila: Decodable {
    let id: String
    let ownerId: String?
    let categoryId: String
    let name: String
    let description: String?
    let address: String?
    let city: String?
    let phone: String?
    let imageURL: String?
    let isActive: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case ownerId = "owner_id"
        case categoryId = "category_id"
        case name
        case description
        case address
        case city
        case phone
        case imageURL = "image_url"
        case isActive = "is_active"
    }
}

private struct ServicioFila: Decodable {
    let id: String
    let businessId: String
    let name: String
    let durationMinutes: Int
    let price: Double
    let isActive: Bool
    let createdAt: String?
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case businessId = "business_id"
        case name
        case durationMinutes = "duration_minutes"
        case price
        case isActive = "is_active"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

private struct HorarioFila: Decodable {
    let id: String
    let businessId: String
    let dayOfWeek: Int
    let opensAt: String?
    let closesAt: String?
    let isAvailable: Bool
    let createdAt: String?
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case businessId = "business_id"
        case dayOfWeek = "day_of_week"
        case opensAt = "opens_at"
        case closesAt = "closes_at"
        case isAvailable = "is_available"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

private struct CitaFila: Decodable {
    let id: String
    let customerId: String
    let businessId: String
    let serviceId: String
    let appointmentDate: String?
    let appointmentTime: String?
    let status: String
    let createdAt: String?
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case customerId = "customer_id"
        case businessId = "business_id"
        case serviceId = "service_id"
        case appointmentDate = "appointment_date"
        case appointmentTime = "appointment_time"
        case status
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

private struct HorarioOcupadoFila: Decodable {
    let appointmentTime: String?

    enum CodingKeys: String, CodingKey {
        case appointmentTime = "appointment_time"
    }
}

private struct CitaOcupadaConServicioFila: Decodable {
    let appointmentTime: String?
    let serviceId: String

    enum CodingKeys: String, CodingKey {
        case appointmentTime = "appointment_time"
        case serviceId = "service_id"
    }
}

private struct CitaCreadaFila: Decodable {
    let id: String
}

private struct NuevaCita: Encodable {
    let customerId: String
    let businessId: String
    let serviceId: String
    let appointmentDate: String
    let appointmentTime: String
    let status: String

    enum CodingKeys: String, CodingKey {
        case customerId = "customer_id"
        case businessId = "business_id"
        case serviceId = "service_id"
        case appointmentDate = "appointment_date"
        case appointmentTime = "appointment_time"
        case status
    }
}

private struct ActualizacionPerfil: Encodable {
    let fullName: String
    let phone: String?
    let avatarURL: String?

    enum CodingKeys: String, CodingKey {
        case fullName = "full_name"
        case phone
        case avatarURL = "avatar_url"
    }
}

private struct ActualizacionNegocio: Encodable {
    let categoryId: String
    let name: String
    let description: String
    let address: String
    let city: String
    let phone: String
    let imageURL: String?
    let isActive: Bool

    enum CodingKeys: String, CodingKey {
        case categoryId = "category_id"
        case name
        case description
        case address
        case city
        case phone
        case imageURL = "image_url"
        case isActive = "is_active"
    }
}

private struct ServicioPayload: Encodable {
    let businessId: String
    let name: String
    let durationMinutes: Int
    let price: Double
    let isActive: Bool

    enum CodingKeys: String, CodingKey {
        case businessId = "business_id"
        case name
        case durationMinutes = "duration_minutes"
        case price
        case isActive = "is_active"
    }
}

private struct HorarioPayload: Encodable {
    let businessId: String
    let dayOfWeek: Int
    let opensAt: String
    let closesAt: String
    let isAvailable: Bool

    enum CodingKeys: String, CodingKey {
        case businessId = "business_id"
        case dayOfWeek = "day_of_week"
        case opensAt = "opens_at"
        case closesAt = "closes_at"
        case isAvailable = "is_available"
    }
}

private struct PerfilFila: Decodable {
    let id: String
    let fullName: String?
    let role: String?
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

private struct CitaConRelacionesFila: Decodable {
    let id: String
    let customerId: String
    let businessId: String
    let serviceId: String
    let appointmentDate: String?
    let appointmentTime: String?
    let status: String
    let createdAt: String?
    let updatedAt: String?
    let business: NombreFila?
    let service: NombreFila?

    enum CodingKeys: String, CodingKey {
        case id
        case customerId = "customer_id"
        case businessId = "business_id"
        case serviceId = "service_id"
        case appointmentDate = "appointment_date"
        case appointmentTime = "appointment_time"
        case status
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case business = "businesses"
        case service = "business_services"
    }
}

private struct NombreFila: Decodable {
    let name: String?
}

extension String {
    var nilIfEmpty: String? {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : self
    }
}
