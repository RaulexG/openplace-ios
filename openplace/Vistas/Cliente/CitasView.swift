import SwiftUI

struct CitasView: View {
    @EnvironmentObject private var sesion: SessionViewModel

    @State private var citas: [AppointmentModel] = []
    @State private var estaCargando = false
    @State private var mensajeError: String?
    @State private var alertaActiva: AlertaCitas?

    private var citasProximas: [AppointmentModel] {
        citas.filter { !$0.estadoVisual.esHistorial }
    }

    private var citasHistorial: [AppointmentModel] {
        citas.filter { $0.estadoVisual.esHistorial }
    }

    var body: some View {
        Group {
            if !sesion.estaAutenticado {
                estadoSinSesion
            } else {
                ZStack {
                    AppTheme.background.ignoresSafeArea()

                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 22) {
                            Text("Citas")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.textPrimary)

                            if estaCargando && citas.isEmpty {
                                progresoInicial
                            } else if citasProximas.isEmpty && citasHistorial.isEmpty {
                                estadoVacio
                            } else {
                                if !citasProximas.isEmpty {
                                    seccionCitas(titulo: "Proximas", citas: citasProximas)
                                }

                                if !citasHistorial.isEmpty {
                                    seccionCitas(titulo: "Historial", citas: citasHistorial)
                                }
                            }

                            if let mensajeError, citas.isEmpty {
                                Text(mensajeError)
                                    .font(.system(size: 14, weight: .medium, design: .rounded))
                                    .foregroundStyle(AppTheme.danger)
                                    .padding(.top, 4)
                            }
                        }
                        .padding(20)
                        .padding(.bottom, 28)
                    }
                    .refreshable {
                        await cargarCitas(mostrarCarga: false)
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .alert("OpenPlace", isPresented: Binding(
            get: { alertaActiva != nil },
            set: { if !$0 { alertaActiva = nil } }
        ), presenting: alertaActiva) { alerta in
            switch alerta {
            case .confirmarCancelacion:
                Button("Volver", role: .cancel) {
                    alertaActiva = nil
                }
                Button("Cancelar cita", role: .destructive) {
                    Task {
                        await cancelarCitaSeleccionada()
                    }
                }
            case .mensaje:
                Button("Aceptar", role: .cancel) {
                    alertaActiva = nil
                }
            }
        } message: { alerta in
            Text(alerta.mensaje)
        }
        .task {
            await cargarCitas()
        }
        .onChange(of: sesion.estaAutenticado) { _, _ in
            Task {
                await cargarCitas()
            }
        }
    }

    private var progresoInicial: some View {
        VStack(spacing: 14) {
            ProgressView()
                .tint(AppTheme.primary)
            Text("Cargando tus citas...")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    private var estadoVacio: some View {
        VStack(spacing: 14) {
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 36, weight: .regular))
                .foregroundStyle(AppTheme.primary)

            Text("Aun no tienes citas registradas.")
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 260)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 48)
    }

    private var estadoSinSesion: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Text("Citas")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Inicia sesion para ver tus citas")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                    Text("Aqui veras el estado de tus citas y podras cancelarlas cuando sea necesario.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .padding(20)
                .background(AppTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .padding(20)
        }
        .background(AppTheme.background)
    }

    private func seccionCitas(titulo: String, citas: [AppointmentModel]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(titulo)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.textPrimary)

            LazyVStack(spacing: 14) {
                ForEach(citas) { cita in
                    TarjetaCitaCliente(
                        cita: cita,
                        estaCargando: estaCargando,
                        onCancelar: {
                            alertaActiva = .confirmarCancelacion(cita)
                        }
                    )
                }
            }
        }
    }

    @MainActor
    private func cargarCitas(mostrarCarga: Bool = true) async {
        guard let usuarioId = sesion.usuarioActual?.id.uuidString else {
            citas = []
            return
        }

        if mostrarCarga {
            estaCargando = true
        }
        mensajeError = nil

        do {
            citas = try await SupabaseManager.shared.obtenerCitasCliente(clienteId: usuarioId)
        } catch {
            if citas.isEmpty {
                mensajeError = "No se pudieron cargar tus citas."
            }
        }

        estaCargando = false
    }

    @MainActor
    private func cancelarCitaSeleccionada() async {
        guard case let .confirmarCancelacion(cita) = alertaActiva else { return }

        estaCargando = true

        do {
            if cita.puedeCancelarse {
                try await SupabaseManager.shared.actualizarEstadoCita(
                    citaId: cita.id,
                    estado: .cancelled
                )

                if let indice = citas.firstIndex(where: { $0.id == cita.id }) {
                    let citaActualizada = AppointmentModel(
                        id: cita.id,
                        customerId: cita.customerId,
                        businessId: cita.businessId,
                        serviceId: cita.serviceId,
                        businessName: cita.businessName,
                        serviceName: cita.serviceName,
                        customerName: cita.customerName,
                        appointmentDate: cita.appointmentDate,
                        dateText: cita.dateText,
                        timeText: cita.timeText,
                        status: .cancelled,
                        createdAt: cita.createdAt,
                        updatedAt: Date()
                    )

                    withAnimation(.easeInOut(duration: 0.2)) {
                        citas[indice] = citaActualizada
                    }
                }

                Task {
                    await cargarCitas(mostrarCarga: false)
                }
            } else {
                mensajeError = "Esa cita ya no se puede cancelar."
                alertaActiva = .mensaje(mensajeError ?? "No se pudo completar la accion.")
                estaCargando = false
                return
            }
        } catch {
            mensajeError = (error as? LocalizedError)?.errorDescription ?? "No se pudo cancelar la cita."
            alertaActiva = .mensaje(mensajeError ?? "No se pudo completar la accion.")
            estaCargando = false
            return
        }

        estaCargando = false
        alertaActiva = nil
    }
}

private enum AlertaCitas: Identifiable {
    case confirmarCancelacion(AppointmentModel)
    case mensaje(String)

    var id: String {
        switch self {
        case let .confirmarCancelacion(cita):
            return "cancelar-\(cita.id)"
        case let .mensaje(texto):
            return "mensaje-\(texto)"
        }
    }

    var mensaje: String {
        switch self {
        case .confirmarCancelacion:
            return "Se liberara el horario de esta cita."
        case let .mensaje(texto):
            return texto
        }
    }
}

private struct TarjetaCitaCliente: View {
    let cita: AppointmentModel
    let estaCargando: Bool
    let onCancelar: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(cita.businessName)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(2)
                        .layoutPriority(1)

                    Text(cita.serviceName)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                EstadoCitaBadge(estado: cita.estadoVisual)
                    .alignmentGuide(.top) { dimension in
                        dimension[.top]
                    }
            }

            Divider()

            HStack(spacing: 16) {
                Label(cita.dateText, systemImage: "calendar")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)

                Label(cita.timeText, systemImage: "clock")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            if cita.puedeCancelarse {
                Button("Cancelar cita") {
                    onCancelar()
                }
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.danger)
                .disabled(estaCargando)
            }
        }
        .padding(18)
        .background(AppTheme.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 10, y: 6)
    }
}

private enum EstadoVisualCita {
    case pendiente
    case aceptada
    case cancelada
    case completada
    case noAtendida

    var titulo: String {
        switch self {
        case .pendiente:
            return "Pendiente"
        case .aceptada:
            return "Aceptada"
        case .cancelada:
            return "Cancelada"
        case .completada:
            return "Completada"
        case .noAtendida:
            return "No atendida"
        }
    }

    var color: Color {
        switch self {
        case .pendiente:
            return AppTheme.warning
        case .aceptada:
            return AppTheme.primary
        case .cancelada:
            return AppTheme.danger
        case .completada:
            return AppTheme.textSecondary
        case .noAtendida:
            return AppTheme.danger
        }
    }

    var esHistorial: Bool {
        self == .cancelada || self == .completada || self == .noAtendida
    }
}

private struct EstadoCitaBadge: View {
    let estado: EstadoVisualCita

    var body: some View {
        Text(estado.titulo)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(estado.color)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(estado.color.opacity(0.14))
            .clipShape(Capsule())
    }
}

private extension AppointmentModel {
    var estadoVisual: EstadoVisualCita {
        switch status {
        case .cancelled:
            return .cancelada
        case .confirmed:
            return isPast ? .completada : .aceptada
        case .pending:
            return isPast ? .noAtendida : .pendiente
        }
    }

    var puedeCancelarse: Bool {
        !isPast && (status == .pending || status == .confirmed)
    }
}
