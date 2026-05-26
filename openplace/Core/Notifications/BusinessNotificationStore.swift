import Foundation

@MainActor
final class BusinessNotificationStore: ObservableObject {
    static let shared = BusinessNotificationStore()

    @Published private(set) var items: [InAppNotificationItem] = []

    var unreadCount: Int {
        items.filter { !$0.isRead }.count
    }

    private let defaults = UserDefaults.standard
    private let itemsKey = "openplace.business_notifications.items"
    private let statusKey = "openplace.business_notifications.last_statuses"

    private init() {
        cargarItems()
    }

    func registrarEstado(citaId: String, estado: AppointmentStatus) {
        var estados = defaults.dictionary(forKey: statusKey) as? [String: String] ?? [:]
        estados[citaId] = estado.rawValue
        defaults.set(estados, forKey: statusKey)
    }

    func sincronizarCambios(citas: [AppointmentModel], nombreNegocio: String) async {
        let estadosPrevios = defaults.dictionary(forKey: statusKey) as? [String: String] ?? [:]
        var estadosActualizados: [String: String] = [:]

        for cita in citas {
            estadosActualizados[cita.id] = cita.status.rawValue

            if let previo = estadosPrevios[cita.id] {
                if previo != cita.status.rawValue, cita.status == .cancelled {
                    agregarNotificacion(
                        id: "business-status-\(cita.id)-cancelled",
                        title: "Cita cancelada",
                        message: "El cliente cancelo la cita de \(cita.serviceName.lowercased())."
                    )
                    await LocalNotificationManager.shared.programarNotificacionInstantanea(
                        id: "business-status-\(cita.id)-cancelled",
                        title: "Cita cancelada",
                        body: "El cliente cancelo una cita en \(nombreNegocio)."
                    )
                    LocalNotificationManager.shared.eliminarRecordatoriosNegocio(citaId: cita.id)
                }
            } else if cita.status == .pending {
                agregarNotificacion(
                    id: "business-status-\(cita.id)-pending",
                    title: "Nueva reservacion",
                    message: "\(cita.customerName ?? "Un cliente") solicito \(cita.serviceName.lowercased())."
                )
                await LocalNotificationManager.shared.programarNotificacionInstantanea(
                    id: "business-status-\(cita.id)-pending",
                    title: "Nueva reservacion",
                    body: "Tienes una nueva solicitud de cita en \(nombreNegocio)."
                )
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

    func marcarComoLeida(id: String) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].isRead = true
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
        await LocalNotificationManager.shared.eliminarTodasLasNotificacionesDeNegocio()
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
