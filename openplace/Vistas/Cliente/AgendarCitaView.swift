import SwiftUI

struct AgendarCitaView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var sesion: SessionViewModel

    let negocio: BusinessModel
    let servicios: [BusinessService]
    let horarios: [BusinessHour]
    var servicioInicialId: String? = nil
    var fechaInicial: Date? = nil

    @State private var servicioSeleccionadoId = ""
    @State private var fechaSeleccionada = Date()
    @State private var horaSeleccionada = ""
    @State private var horasDisponibles: [String] = []
    @State private var estaGuardando = false
    @State private var estaCargandoDisponibilidad = false
    @State private var mostrarAlerta = false
    @State private var mensajeAlerta = ""

    private var servicioSeleccionado: BusinessService? {
        servicios.first(where: { $0.id == servicioSeleccionadoId })
    }

    private var opcionesFecha: [Date] {
        let calendario = Calendar.current
        let inicioDia = calendario.startOfDay(for: Date())

        return (0..<7).compactMap {
            calendario.date(byAdding: .day, value: $0, to: inicioDia)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                SectionHeader(title: "Agendar cita", subtitle: negocio.name)

                bloqueServicios
                bloqueFechas
                bloqueHoras

                if estaGuardando {
                    HStack {
                        Spacer()
                        ProgressView()
                            .tint(AppTheme.primary)
                        Spacer()
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 96)
        }
        .background(AppTheme.background)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                if let servicioSeleccionado, !horaSeleccionada.isEmpty {
                    Text("\(servicioSeleccionado.name) • \(textoFechaSeleccionada) • \(horaSeleccionada)")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineLimit(1)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button("Confirmar cita") {
                    Task {
                        await confirmarCita()
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(estaGuardando || servicioSeleccionadoId.isEmpty || horaSeleccionada.isEmpty)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(AppTheme.background.opacity(0.96))
        }
        .navigationTitle("Agendar")
        .navigationBarTitleDisplayMode(.inline)
        .alert("OpenPlace", isPresented: $mostrarAlerta) {
            Button("Aceptar") {
                if mensajeAlerta == "Cita pendiente." {
                    dismiss()
                }
            }
        } message: {
            Text(mensajeAlerta)
        }
        .task {
            servicioSeleccionadoId = servicioInicialId ?? servicios.first?.id ?? ""
            fechaSeleccionada = fechaInicial ?? opcionesFecha.first ?? Date()
            await cargarDisponibilidad()
        }
        .onChange(of: fechaSeleccionada) { _, _ in
            Task {
                await cargarDisponibilidad()
            }
        }
        .onChange(of: servicioSeleccionadoId) { _, _ in
            Task {
                await cargarDisponibilidad()
            }
        }
    }

    private var bloqueServicios: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Servicio")
                .font(.system(size: 18, weight: .bold, design: .rounded))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(servicios) { servicio in
                        Button {
                            servicioSeleccionadoId = servicio.id
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(servicio.name)
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .foregroundStyle(servicioSeleccionadoId == servicio.id ? .white : AppTheme.textPrimary)
                                    .lineLimit(1)

                                Text("\(servicio.durationMinutes) min • $\(Int(servicio.price))")
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundStyle(servicioSeleccionadoId == servicio.id ? Color.white.opacity(0.88) : AppTheme.textSecondary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 14)
                            .frame(width: 180, alignment: .leading)
                            .background(servicioSeleccionadoId == servicio.id ? AppTheme.primary : AppTheme.cardBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(servicioSeleccionadoId == servicio.id ? AppTheme.primary : AppTheme.border, lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var bloqueFechas: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Dia")
                .font(.system(size: 18, weight: .bold, design: .rounded))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(opcionesFecha.enumerated()), id: \.offset) { _, fecha in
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
        VStack(alignment: .leading, spacing: 12) {
            Text("Hora")
                .font(.system(size: 18, weight: .bold, design: .rounded))

            if estaCargandoDisponibilidad {
                ProgressView()
                    .tint(AppTheme.primary)
            } else if horasDisponibles.isEmpty {
                Text(mensajeDisponibilidad)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.top, 4)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(horasDisponibles.enumerated()), id: \.offset) { _, hora in
                            Button {
                                horaSeleccionada = hora
                            } label: {
                                Text(hora)
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundStyle(horaSeleccionada == hora ? .white : AppTheme.textPrimary)
                                    .padding(.horizontal, 16)
                                    .frame(height: 46)
                                    .background(horaSeleccionada == hora ? AppTheme.primary : AppTheme.cardBackground)
                                    .overlay(
                                        Capsule()
                                            .stroke(horaSeleccionada == hora ? AppTheme.primary : AppTheme.border, lineWidth: 1)
                                    )
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func cargarDisponibilidad() async {
        estaCargandoDisponibilidad = true
        horaSeleccionada = ""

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
        let generadas = generarHoras(
            apertura: horario.openTime,
            cierre: horario.closeTime,
            duracion: duracion
        )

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

    private func confirmarCita() async {
        guard let usuarioId = sesion.usuarioActual?.id.uuidString else {
            mensajeAlerta = "Necesitas iniciar sesion para continuar."
            mostrarAlerta = true
            return
        }

        estaGuardando = true

        do {
            let fecha = combinar(fecha: fechaSeleccionada, hora: horaSeleccionada)
            let citaId = try await SupabaseManager.shared.crearCita(
                customerId: usuarioId,
                businessId: negocio.id,
                serviceId: servicioSeleccionadoId,
                fecha: fecha
            )
            await InAppNotificationStore.shared.registrarEstadoInicial(
                citaId: citaId,
                estado: .pending
            )
            await LocalNotificationManager.shared.programarRecordatorios(
                citaId: citaId,
                titulo: negocio.name,
                subtitulo: servicioSeleccionado?.name ?? "tu servicio",
                fecha: fecha
            )

            mensajeAlerta = "Cita pendiente."
        } catch {
            mensajeAlerta = (error as? LocalizedError)?.errorDescription ?? "No se pudo guardar la cita"
        }

        estaGuardando = false
        mostrarAlerta = true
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

    private func diaDeNegocio(from fecha: Date) -> Int {
        let weekday = Calendar.current.component(.weekday, from: fecha)
        return (weekday + 6) % 7
    }

    private func horarioDisponibleEnTiempoReal(_ hora: String, en fecha: Date) -> Bool {
        let cita = combinar(fecha: fecha, hora: hora)
        return cita > Date().addingTimeInterval(300)
    }

    private func abreviaturaDia(_ fecha: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "EEE"
        return formatter.string(from: fecha).capitalized
    }

    private func numeroDia(_ fecha: Date) -> String {
        let dia = Calendar.current.component(.day, from: fecha)
        return String(dia)
    }

    private func esMismaFecha(_ lhs: Date, _ rhs: Date) -> Bool {
        Calendar.current.isDate(lhs, inSameDayAs: rhs)
    }

    private var textoFechaSeleccionada: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "d MMM"
        return formatter.string(from: fechaSeleccionada)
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
