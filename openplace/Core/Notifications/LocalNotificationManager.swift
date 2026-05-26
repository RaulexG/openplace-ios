import Foundation
import UserNotifications

@MainActor
final class LocalNotificationManager {
    static let shared = LocalNotificationManager()

    private let center = UNUserNotificationCenter.current()
    private let reminderOffsetsCliente: [TimeInterval] = [24 * 60 * 60, 60 * 60, 0]
    private let reminderOffsetsNegocio: [TimeInterval] = [60 * 60, 0]

    private init() {}

    func solicitarPermisosSiHaceFalta() {
        let center = self.center

        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .notDetermined else { return }

            center.requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
        }
    }

    func sincronizarRecordatorios(citas: [AppointmentModel]) async {
        let permitidas = await autorizacionPermitida()
        guard permitidas else { return }

        let futuras = citas.filter { $0.status != .cancelled && $0.appointmentDate > Date() }
        let idsVigentes = Set(futuras.flatMap { identificadoresRecordatoriosCliente($0.id) })

        let pendientes = await pendingRequests()
        let idsPendientes = Set(pendientes.map(\.identifier))
        let idsObsoletos = idsPendientes.filter {
            $0.hasPrefix("appointment-reminder-") && !idsVigentes.contains($0)
        }

        if !idsObsoletos.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: Array(idsObsoletos))
        }

        for cita in futuras {
            await programarRecordatorios(
                citaId: cita.id,
                titulo: cita.businessName,
                subtitulo: cita.serviceName,
                fecha: cita.appointmentDate
            )
        }
    }

    func programarRecordatorios(
        citaId: String,
        titulo: String,
        subtitulo: String,
        fecha: Date
    ) async {
        let permitidas = await autorizacionPermitida()
        guard permitidas else { return }

        let identificadores = identificadoresRecordatoriosCliente(citaId)
        center.removePendingNotificationRequests(withIdentifiers: identificadores)

        for offset in reminderOffsetsCliente {
            let disparo = fecha.addingTimeInterval(-offset)
            guard disparo > Date() else { continue }

            let content = UNMutableNotificationContent()
            content.title = "Recordatorio de cita"
            content.body = mensajeRecordatorio(
                negocio: titulo,
                servicio: subtitulo,
                offset: offset
            )
            content.sound = .default

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: disparo
            )

            let request = UNNotificationRequest(
                identifier: identificador(citaId: citaId, offset: offset),
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            )

            try? await center.add(request)
        }
    }

    func eliminarRecordatorios(citaId: String) {
        let ids = identificadoresRecordatoriosCliente(citaId)
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }

    func sincronizarRecordatoriosNegocio(citas: [AppointmentModel], negocio: String) async {
        let permitidas = await autorizacionPermitida()
        guard permitidas else { return }

        let futuras = citas.filter { $0.status == .confirmed && $0.appointmentDate > Date() }
        let idsVigentes = Set(futuras.flatMap { identificadoresRecordatoriosNegocio($0.id) })

        let pendientes = await pendingRequests()
        let idsPendientes = Set(pendientes.map(\.identifier))
        let idsObsoletos = idsPendientes.filter {
            $0.hasPrefix("business-appointment-reminder-") && !idsVigentes.contains($0)
        }

        if !idsObsoletos.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: Array(idsObsoletos))
        }

        for cita in futuras {
            await programarRecordatoriosNegocio(
                citaId: cita.id,
                cliente: cita.customerName ?? "Cliente",
                servicio: cita.serviceName,
                negocio: negocio,
                fecha: cita.appointmentDate
            )
        }
    }

    func programarRecordatoriosNegocio(
        citaId: String,
        cliente: String,
        servicio: String,
        negocio: String,
        fecha: Date
    ) async {
        let permitidas = await autorizacionPermitida()
        guard permitidas else { return }

        let identificadores = identificadoresRecordatoriosNegocio(citaId)
        center.removePendingNotificationRequests(withIdentifiers: identificadores)

        for offset in reminderOffsetsNegocio {
            let disparo = fecha.addingTimeInterval(-offset)
            guard disparo > Date() else { continue }

            let content = UNMutableNotificationContent()
            content.title = "Agenda del negocio"
            content.body = mensajeRecordatorioNegocio(
                cliente: cliente,
                servicio: servicio,
                negocio: negocio,
                offset: offset
            )
            content.sound = .default

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: disparo
            )

            let request = UNNotificationRequest(
                identifier: identificadorRecordatorioNegocio(citaId: citaId, offset: offset),
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            )

            try? await center.add(request)
        }
    }

    func eliminarRecordatoriosNegocio(citaId: String) {
        let ids = identificadoresRecordatoriosNegocio(citaId)
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }

    func programarNotificacionInstantanea(id: String, title: String, body: String) async {
        let permitidas = await autorizacionPermitida()
        guard permitidas else { return }

        center.removePendingNotificationRequests(withIdentifiers: [id])

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: id,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )

        try? await center.add(request)
    }

    func eliminarNotificaciones(ids: [String]) {
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }

    func eliminarTodasLasNotificacionesDeLaApp() async {
        let pendientes = await pendingRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix("appointment-reminder-") || $0.hasPrefix("status-") }

        if !pendientes.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: pendientes)
        }

        center.removeAllDeliveredNotifications()
    }

    func eliminarTodasLasNotificacionesDeNegocio() async {
        let pendientes = await pendingRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix("business-appointment-reminder-") || $0.hasPrefix("business-status-") }

        if !pendientes.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: pendientes)
        }

        let entregadas = await deliveredIdentifiers()
            .filter { $0.hasPrefix("business-appointment-reminder-") || $0.hasPrefix("business-status-") }

        if !entregadas.isEmpty {
            center.removeDeliveredNotifications(withIdentifiers: entregadas)
        }
    }

    private func autorizacionPermitida() async -> Bool {
        await withCheckedContinuation { continuation in
            center.getNotificationSettings { settings in
                let status = settings.authorizationStatus
                continuation.resume(returning: status == .authorized || status == .provisional)
            }
        }
    }

    private func pendingRequests() async -> [UNNotificationRequest] {
        await withCheckedContinuation { continuation in
            center.getPendingNotificationRequests { requests in
                continuation.resume(returning: requests)
            }
        }
    }

    private func deliveredIdentifiers() async -> [String] {
        await withCheckedContinuation { continuation in
            center.getDeliveredNotifications { notifications in
                continuation.resume(returning: notifications.map { $0.request.identifier })
            }
        }
    }

    private func mensajeRecordatorio(negocio: String, servicio: String, offset: TimeInterval) -> String {
        switch Int(offset) {
        case 24 * 60 * 60:
            return "Tienes \(servicio.lowercased()) en \(negocio) manana."
        case 60 * 60:
            return "Tu cita de \(servicio.lowercased()) en \(negocio) es en 1 hora."
        default:
            return "Ya es hora de tu cita de \(servicio.lowercased()) en \(negocio)."
        }
    }

    private func identificadoresRecordatoriosCliente(_ citaId: String) -> [String] {
        reminderOffsetsCliente.map { identificador(citaId: citaId, offset: $0) }
    }

    private func identificador(citaId: String, offset: TimeInterval) -> String {
        "appointment-reminder-\(citaId)-\(Int(offset))"
    }

    private func identificadoresRecordatoriosNegocio(_ citaId: String) -> [String] {
        reminderOffsetsNegocio.map { identificadorRecordatorioNegocio(citaId: citaId, offset: $0) }
    }

    private func identificadorRecordatorioNegocio(citaId: String, offset: TimeInterval) -> String {
        "business-appointment-reminder-\(citaId)-\(Int(offset))"
    }

    private func mensajeRecordatorioNegocio(cliente: String, servicio: String, negocio: String, offset: TimeInterval) -> String {
        switch Int(offset) {
        case 60 * 60:
            return "\(cliente) llega en 1 hora para \(servicio.lowercased()) en \(negocio)."
        default:
            return "Ya es hora de atender a \(cliente) por \(servicio.lowercased())."
        }
    }
}
