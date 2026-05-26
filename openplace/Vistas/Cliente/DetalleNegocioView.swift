import SwiftUI

struct DetalleNegocioView: View {
    let negocio: BusinessModel
    let esInvitado: Bool

    @State private var servicios: [BusinessService] = []
    @State private var horarios: [BusinessHour] = []
    @State private var estaCargando = false
    @State private var estaCargandoDisponibilidad = false
    @State private var mensajeError: String?
    @State private var mostrarAcceso = false
    @State private var servicioSeleccionadoId = ""
    @State private var fechaSeleccionada = Date()
    @State private var horasDisponibles: [String] = []
    @State private var solicitudRapida: SolicitudCitaRapida?

    private var serviciosActivos: [BusinessService] {
        servicios.filter(\.isActive)
    }

    private var servicioSeleccionado: BusinessService? {
        serviciosActivos.first(where: { $0.id == servicioSeleccionadoId })
    }

    private var fechasRapidas: [Date] {
        let calendario = Calendar.current
        let inicioDia = calendario.startOfDay(for: Date())

        return (0..<7).compactMap {
            calendario.date(byAdding: .day, value: $0, to: inicioDia)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                BusinessImageView(business: negocio, height: 240)
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))

                Text(negocio.name)
                    .font(.system(size: 30, weight: .bold, design: .rounded))

                Text("\(negocio.categoryName) | \(negocio.city)")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)

                Text(negocio.description)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)

                VStack(alignment: .leading, spacing: 12) {
                    infoRow(icono: "location", texto: negocio.address)
                    infoRow(icono: "phone", texto: negocio.phone)
                }

                bloqueReserva

                if let mensajeError {
                    Text(mensajeError)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.danger)
                }
            }
            .padding(20)
            .padding(.bottom, 24)
        }
        .background(AppTheme.background)
        .navigationTitle("Detalle")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $mostrarAcceso) {
            FlujoAccesoView()
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $solicitudRapida) { solicitud in
            ConfirmarCitaRapidaSheet(
                negocio: negocio,
                servicio: solicitud.servicio,
                fecha: solicitud.fecha,
                hora: solicitud.hora
            )
            .presentationDetents([.height(420)])
            .presentationDragIndicator(.visible)
        }
        .refreshable {
            servicios = []
            horarios = []
            horasDisponibles = []
            await cargarDatos()
        }
        .task {
            await cargarDatos()
        }
        .onChange(of: servicioSeleccionadoId) { _, _ in
            Task {
                await cargarDisponibilidadRapida()
            }
        }
        .onChange(of: fechaSeleccionada) { _, _ in
            Task {
                await cargarDisponibilidadRapida()
            }
        }
    }

    private func infoRow(icono: String, texto: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icono)
                .foregroundStyle(AppTheme.primary)
            Text(texto)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)
        }
    }

    private var bloqueReserva: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Reserva tu cita")
                .font(.system(size: 22, weight: .bold, design: .rounded))

            if estaCargando {
                ProgressView()
                    .tint(AppTheme.primary)
            } else {
                bloqueServicios
                bloqueFechas
                bloqueHoras
            }
        }
    }

    private var bloqueServicios: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Servicios")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)

            if serviciosActivos.isEmpty {
                Text("Este negocio aun no tiene servicios disponibles.")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(serviciosActivos) { servicio in
                            Button {
                                servicioSeleccionadoId = servicio.id
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(servicio.name)
                                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                                        .foregroundStyle(servicioSeleccionadoId == servicio.id ? .white : AppTheme.textPrimary)
                                        .lineLimit(1)

                                    Text("\(servicio.durationMinutes) min • $\(Int(servicio.price))")
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundStyle(servicioSeleccionadoId == servicio.id ? Color.white.opacity(0.9) : AppTheme.textSecondary)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 14)
                                .frame(width: 190, alignment: .leading)
                                .background(servicioSeleccionadoId == servicio.id ? AppTheme.primary : AppTheme.primarySoft)
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var bloqueFechas: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Dia")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(fechasRapidas.enumerated()), id: \.offset) { _, fecha in
                        Button {
                            fechaSeleccionada = fecha
                        } label: {
                            VStack(spacing: 4) {
                                Text(abreviaturaDia(fecha))
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                Text(numeroDia(fecha))
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(esMismaFecha(fecha, fechaSeleccionada) ? .white : AppTheme.textPrimary)
                            .frame(width: 68, height: 72)
                            .background(esMismaFecha(fecha, fechaSeleccionada) ? AppTheme.primary : AppTheme.cardBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(esMismaFecha(fecha, fechaSeleccionada) ? AppTheme.primary : AppTheme.border, lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var bloqueHoras: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Horarios")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)

            if estaCargandoDisponibilidad {
                ProgressView()
                    .tint(AppTheme.primary)
            } else if horasDisponibles.isEmpty {
                Text(mensajeDisponibilidad)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(horasDisponibles.enumerated()), id: \.offset) { _, hora in
                            Button {
                                seleccionarHoraRapida(hora)
                            } label: {
                                Text(hora)
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 16)
                                    .frame(height: 46)
                                    .background(AppTheme.primary)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func seleccionarHoraRapida(_ hora: String) {
        guard !esInvitado else {
            mostrarAcceso = true
            return
        }

        guard let servicio = servicioSeleccionado else { return }
        solicitudRapida = SolicitudCitaRapida(servicio: servicio, fecha: fechaSeleccionada, hora: hora)
    }

    private func cargarDatos() async {
        guard servicios.isEmpty && horarios.isEmpty else { return }

        estaCargando = true
        mensajeError = nil

        do {
            async let serviciosTask = SupabaseManager.shared.obtenerServicios(negocioId: negocio.id)
            async let horariosTask = SupabaseManager.shared.obtenerHorarios(negocioId: negocio.id)

            let (serviciosCargados, horariosCargados) = try await (serviciosTask, horariosTask)
            servicios = serviciosCargados.isEmpty ? MockData.services.filter { $0.businessId == negocio.id } : serviciosCargados
            horarios = horariosCargados.isEmpty ? MockData.businessHours.filter { $0.businessId == negocio.id } : horariosCargados
            servicioSeleccionadoId = serviciosActivos.first?.id ?? ""
            fechaSeleccionada = fechasRapidas.first ?? Date()
            await cargarDisponibilidadRapida()
        } catch {
            servicios = MockData.services.filter { $0.businessId == negocio.id }
            horarios = MockData.businessHours.filter { $0.businessId == negocio.id }
            servicioSeleccionadoId = serviciosActivos.first?.id ?? ""
            fechaSeleccionada = fechasRapidas.first ?? Date()
            await cargarDisponibilidadRapida()

            if servicios.isEmpty && horarios.isEmpty {
                mensajeError = "No fue posible cargar la informacion del negocio."
            }
        }

        estaCargando = false
    }

    private func cargarDisponibilidadRapida() async {
        guard !servicioSeleccionadoId.isEmpty else {
            horasDisponibles = []
            return
        }

        estaCargandoDisponibilidad = true

        let diaSeleccionado = diaDeNegocio(from: fechaSeleccionada)
        guard let horario = horarios.first(where: { $0.dayOfWeek == diaSeleccionado }) else {
            horasDisponibles = []
            estaCargandoDisponibilidad = false
            return
        }

        guard horario.isAvailable else {
            horasDisponibles = []
            estaCargandoDisponibilidad = false
            return
        }

        let duracion = servicioSeleccionado?.durationMinutes ?? 30
        let generadas = generarHoras(apertura: horario.openTime, cierre: horario.closeTime, duracion: duracion)

        do {
            let bloqueadas = try await SupabaseManager.shared.obtenerHorasBloqueadas(
                negocioId: negocio.id,
                fecha: fechaSeleccionada,
                duracionMinutos: duracion,
                candidatas: generadas
            )
            horasDisponibles = generadas
                .filter { !bloqueadas.contains($0) }
                .filter { horarioDisponibleEnTiempoReal($0, en: fechaSeleccionada) }
        } catch {
            horasDisponibles = generadas.filter { horarioDisponibleEnTiempoReal($0, en: fechaSeleccionada) }
        }

        estaCargandoDisponibilidad = false
    }

    private func generarHoras(apertura: String, cierre: String, duracion: Int) -> [String] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "hh:mm a"

        guard
            let inicio = formatter.date(from: apertura),
            let fin = formatter.date(from: cierre)
        else {
            return []
        }

        var resultado: [String] = []
        var actual = inicio
        let calendario = Calendar.current

        while actual < fin {
            let finalServicio = calendario.date(byAdding: .minute, value: duracion, to: actual) ?? actual
            if finalServicio <= fin {
                resultado.append(formatter.string(from: actual))
            }
            actual = calendario.date(byAdding: .minute, value: 30, to: actual) ?? fin
        }

        return resultado
    }

    private func diaDeNegocio(from fecha: Date) -> Int {
        let weekday = Calendar.current.component(.weekday, from: fecha)
        return (weekday + 6) % 7
    }

    private func horarioDisponibleEnTiempoReal(_ hora: String, en fecha: Date) -> Bool {
        let cita = combinar(fecha: fecha, hora: hora)
        return cita > Date().addingTimeInterval(300)
    }

    private func combinar(fecha: Date, hora: String) -> Date {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "hh:mm a"

        let calendario = Calendar.current
        let fechaHora = formatter.date(from: hora) ?? fecha
        let componentes = calendario.dateComponents([.hour, .minute], from: fechaHora)

        return calendario.date(
            bySettingHour: componentes.hour ?? 9,
            minute: componentes.minute ?? 0,
            second: 0,
            of: fecha
        ) ?? fecha
    }

    private func abreviaturaDia(_ fecha: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "EEE"
        return formatter.string(from: fecha).capitalized
    }

    private func numeroDia(_ fecha: Date) -> String {
        String(Calendar.current.component(.day, from: fecha))
    }

    private func esMismaFecha(_ lhs: Date, _ rhs: Date) -> Bool {
        Calendar.current.isDate(lhs, inSameDayAs: rhs)
    }

    private var mensajeDisponibilidad: String {
        let diaSeleccionado = diaDeNegocio(from: fechaSeleccionada)

        guard let horario = horarios.first(where: { $0.dayOfWeek == diaSeleccionado }) else {
            return "Ese negocio no tiene horario configurado para ese dia."
        }

        if !horario.isAvailable {
            return "Ese dia el negocio no esta atendiendo."
        }

        if esMismaFecha(fechaSeleccionada, Date()) {
            let duracion = servicioSeleccionado?.durationMinutes ?? 30
            let generadas = generarHoras(apertura: horario.openTime, cierre: horario.closeTime, duracion: duracion)
                .filter { horarioDisponibleEnTiempoReal($0, en: fechaSeleccionada) }

            if generadas.isEmpty {
                return "El negocio ya no tiene horarios disponibles para hoy."
            }
        }

        return "No hay horarios disponibles para esa fecha."
    }
}

private struct SolicitudCitaRapida: Identifiable {
    let id = UUID()
    let servicio: BusinessService
    let fecha: Date
    let hora: String
}

private struct ConfirmarCitaRapidaSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var sesion: SessionViewModel

    let negocio: BusinessModel
    let servicio: BusinessService
    let fecha: Date
    let hora: String

    @State private var estaGuardando = false
    @State private var mostrarAlerta = false
    @State private var mensajeAlerta = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(negocio.name)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .lineLimit(2)

                Text(servicio.name)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            VStack(alignment: .leading, spacing: 14) {
                resumen(icono: "calendar", texto: textoFecha)
                resumen(icono: "clock", texto: hora)
                resumen(icono: "scissors", texto: "\(servicio.durationMinutes) min")
                resumen(icono: "banknote", texto: "$\(Int(servicio.price)) MXN")
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

            if estaGuardando {
                HStack {
                    Spacer()
                    ProgressView()
                        .tint(AppTheme.primary)
                    Spacer()
                }
            }

            Spacer(minLength: 0)
        }
        .padding(20)
        .background(AppTheme.background)
        .safeAreaInset(edge: .bottom) {
            Button("Reservar") {
                Task {
                    await confirmarCita()
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(estaGuardando)
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 12)
            .background(AppTheme.background)
        }
        .alert("OpenPlace", isPresented: $mostrarAlerta) {
            Button("Aceptar") {
                if mensajeAlerta == "Cita pendiente." {
                    dismiss()
                }
            }
        } message: {
            Text(mensajeAlerta)
        }
    }

    private func confirmarCita() async {
        guard let usuarioId = sesion.usuarioActual?.id.uuidString else {
            mensajeAlerta = "Necesitas iniciar sesion para continuar."
            mostrarAlerta = true
            return
        }

        estaGuardando = true

        do {
            let fechaConfirmada = combinar(fecha: fecha, hora: hora)
            let citaId = try await SupabaseManager.shared.crearCita(
                customerId: usuarioId,
                businessId: negocio.id,
                serviceId: servicio.id,
                fecha: fechaConfirmada
            )
            await InAppNotificationStore.shared.registrarEstadoInicial(
                citaId: citaId,
                estado: .pending
            )
            await LocalNotificationManager.shared.programarRecordatorios(
                citaId: citaId,
                titulo: negocio.name,
                subtitulo: servicio.name,
                fecha: fechaConfirmada
            )
            mensajeAlerta = "Cita pendiente."
        } catch {
            mensajeAlerta = (error as? LocalizedError)?.errorDescription ?? "No se pudo guardar la cita"
        }

        estaGuardando = false
        mostrarAlerta = true
    }

    private func resumen(icono: String, texto: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icono)
                .foregroundStyle(AppTheme.primary)
            Text(texto)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(AppTheme.textPrimary)
        }
    }

    private var textoFecha: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "EEEE d 'de' MMMM"
        return formatter.string(from: fecha).capitalized
    }

    private func combinar(fecha: Date, hora: String) -> Date {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "hh:mm a"

        let calendario = Calendar.current
        let fechaHora = formatter.date(from: hora) ?? fecha
        let componentes = calendario.dateComponents([.hour, .minute], from: fechaHora)

        return calendario.date(
            bySettingHour: componentes.hour ?? 9,
            minute: componentes.minute ?? 0,
            second: 0,
            of: fecha
        ) ?? fecha
    }
}
