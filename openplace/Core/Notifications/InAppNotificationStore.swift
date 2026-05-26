import Foundation

struct InAppNotificationItem: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let message: String
    let createdAt: Date
    var isRead: Bool
}

@MainActor
final class InAppNotificationStore: ObservableObject {
    static let shared = InAppNotificationStore()

    @Published private(set) var items: [InAppNotificationItem] = []

    var unreadCount: Int {
        items.filter { !$0.isRead }.count
    }

    private let defaults = UserDefaults.standard
    private let itemsKey = "openplace.in_app_notifications.items"
    private let statusKey = "openplace.in_app_notifications.last_statuses"

    private init() {
        cargarItems()
    }

    func registrarEstadoInicial(citaId: String, estado: AppointmentStatus) {
        var estados = defaults.dictionary(forKey: statusKey) as? [String: String] ?? [:]
        estados[citaId] = estado.rawValue
        defaults.set(estados, forKey: statusKey)
    }

    func sincronizarCambiosDeEstado(citas: [AppointmentModel]) async {
        let estadosPrevios = defaults.dictionary(forKey: statusKey) as? [String: String] ?? [:]
        var estadosActualizados: [String: String] = [:]

        for cita in citas {
            estadosActualizados[cita.id] = cita.status.rawValue

            guard let previo = estadosPrevios[cita.id], previo != cita.status.rawValue else { continue }

            switch cita.status {
            case .confirmed:
                agregarNotificacion(
                    id: "status-\(cita.id)-confirmed",
                    title: "Cita aceptada",
                    message: "\(cita.businessName) acepto tu cita de \(cita.serviceName.lowercased())."
                )
                await LocalNotificationManager.shared.programarNotificacionInstantanea(
                    id: "status-\(cita.id)-confirmed",
                    title: "Cita aceptada",
                    body: "\(cita.businessName) acepto tu cita de \(cita.serviceName.lowercased())."
                )
            case .cancelled:
                agregarNotificacion(
                    id: "status-\(cita.id)-cancelled",
                    title: "Cita cancelada",
                    message: "\(cita.businessName) marco como cancelada tu cita de \(cita.serviceName.lowercased())."
                )
                LocalNotificationManager.shared.eliminarRecordatorios(citaId: cita.id)
                await LocalNotificationManager.shared.programarNotificacionInstantanea(
                    id: "status-\(cita.id)-cancelled",
                    title: "Cita cancelada",
                    body: "\(cita.businessName) marco como cancelada tu cita de \(cita.serviceName.lowercased())."
                )
            case .pending:
                break
            }
        }

        defaults.set(estadosActualizados, forKey: statusKey)
    }

    func marcarTodasComoLeidas() {
        items = items.map {
            var item = $0
            item.isRead = true
            return item
        }
        guardarItems()
    }

    func eliminarNotificacion(id: String) {
        items.removeAll { $0.id == id }
        guardarItems()
        LocalNotificationManager.shared.eliminarNotificaciones(ids: [id])
    }

    func eliminarTodas() async {
        items = []
        guardarItems()
        await LocalNotificationManager.shared.eliminarTodasLasNotificacionesDeLaApp()
    }

    func marcarComoLeida(id: String) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].isRead = true
        guardarItems()
    }

    private func agregarNotificacion(id: String, title: String, message: String) {
        guard !items.contains(where: { $0.id == id }) else { return }

        let item = InAppNotificationItem(
            id: id,
            title: title,
            message: message,
            createdAt: Date(),
            isRead: false
        )

        items.insert(item, at: 0)
        items = Array(items.prefix(30))
        guardarItems()
    }

    private func cargarItems() {
        guard
            let data = defaults.data(forKey: itemsKey),
            let decoded = try? JSONDecoder().decode([InAppNotificationItem].self, from: data)
        else {
            items = []
            return
        }

        items = decoded
    }

    private func guardarItems() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        defaults.set(data, forKey: itemsKey)
    }
}
