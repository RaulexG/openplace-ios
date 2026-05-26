import SwiftUI

struct CitasView: View {
    @EnvironmentObject private var sesion: SessionViewModel

    @State private var citas: [AppointmentModel] = []
    @State private var estaCargando = false
    @State private var mensajeError: String?
    @State private var citaPorCancelar: AppointmentModel?
    @State private var mostrarHistorialCompleto = false

    private var citasProximas: [AppointmentModel] {
        citas
            .filter { !$0.estadoVisual.esHistorial }
            .sorted { $0.appointmentDate < $1.appointmentDate }
    }

    private var citasHistorial: [AppointmentModel] {
        citas
            .filter { $0.estadoVisual.esHistorial }
            .sorted { $0.appointmentDate > $1.appointmentDate }
    }

    private var historialVisible: [AppointmentModel] {
        mostrarHistorialCompleto ? citasHistorial : Array(citasHistorial.prefix(3))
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
                                    seccionHistorial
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
        .sheet(item: $citaPorCancelar) { cita in
            ConfirmarCancelacionCitaSheet(
                cita: cita,
                onConfirmar: { cita in
                    await cancelarCita(cita)
                }
            )
            .presentationDetents([.height(360)])
            .presentationDragIndicator(.visible)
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
                            citaPorCancelar = cita
                        }
                    )
                }
            }
        }
    }

    private var seccionHistorial: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Historial")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                if citasHistorial.count > 3 {
                    Button(mostrarHistorialCompleto ? "Ver menos" : "Ver mas") {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            mostrarHistorialCompleto.toggle()
                        }
                    }
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.primary)
                }
            }

            LazyVStack(spacing: 14) {
                ForEach(historialVisible) { cita in
                    TarjetaCitaCliente(
                        cita: cita,
                        estaCargando: estaCargando,
                        onCancelar: {}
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
            await LocalNotificationManager.shared.sincronizarRecordatorios(citas: citas)
            await InAppNotificationStore.shared.sincronizarCambiosDeEstado(citas: citas)
        } catch {
            if citas.isEmpty {
                mensajeError = "No se pudieron cargar tus citas."
            }
        }

        estaCargando = false
    }

    @MainActor
    private func cancelarCita(_ cita: AppointmentModel) async -> ResultadoCancelacion {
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

                LocalNotificationManager.shared.eliminarRecordatorios(citaId: cita.id)
                estaCargando = false
                return .exito("La cita fue cancelada.")
            } else {
                estaCargando = false
                return .error("Esa cita ya no se puede cancelar.")
            }
        } catch {
            estaCargando = false
            return .error((error as? LocalizedError)?.errorDescription ?? "No se pudo cancelar la cita.")
        }
    }
}

private enum ResultadoCancelacion {
    case exito(String)
    case error(String)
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

private struct ConfirmarCancelacionCitaSheet: View {
    @Environment(\.dismiss) private var dismiss

    let cita: AppointmentModel
    let onConfirmar: (AppointmentModel) async -> ResultadoCancelacion

    @State private var estaGuardando = false
    @State private var mostrarAlerta = false
    @State private var mensajeAlerta = ""
    @State private var fueExito = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Button("Volver") {
                    dismiss()
                }
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)

                Spacer()

                Text("Cancelar cita")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(cita.businessName)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .lineLimit(2)

                Text(cita.serviceName)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            VStack(alignment: .leading, spacing: 12) {
                filaResumen(icono: "calendar", texto: cita.dateText)
                filaResumen(icono: "clock", texto: cita.timeText)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

            Text("Se liberara el horario de esta cita.")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)

            Spacer(minLength: 0)
        }
        .padding(20)
        .background(AppTheme.background)
        .safeAreaInset(edge: .bottom) {
            Button("Cancelar cita") {
                Task {
                    await ejecutarCancelacion()
                }
            }
            .font(.system(size: 17, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(AppTheme.danger.opacity(estaGuardando ? 0.65 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .disabled(estaGuardando)
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 12)
            .background(AppTheme.background)
        }
        .alert("OpenPlace", isPresented: $mostrarAlerta) {
            Button("Aceptar") {
                if fueExito {
                    dismiss()
                }
            }
        } message: {
            Text(mensajeAlerta)
        }
    }

    private func filaResumen(icono: String, texto: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icono)
                .foregroundStyle(AppTheme.primary)
            Text(texto)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(AppTheme.textPrimary)
        }
    }

    private func ejecutarCancelacion() async {
        estaGuardando = true
        switch await onConfirmar(cita) {
        case let .exito(mensaje):
            fueExito = true
            mensajeAlerta = mensaje
        case let .error(mensaje):
            fueExito = false
            mensajeAlerta = mensaje
        }
        estaGuardando = false
        mostrarAlerta = true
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
