import SwiftUI

struct AgendarCitaView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var sesion: SessionViewModel

    let negocio: BusinessModel
    let servicios: [BusinessService]
    let horarios: [BusinessHour]

    @State private var servicioSeleccionadoId = ""
    @State private var fechaSeleccionada = Date()
    @State private var horaSeleccionada = ""
    @State private var horasDisponibles: [String] = []
    @State private var estaGuardando = false
    @State private var estaCargandoDisponibilidad = false
    @State private var mostrarAlerta = false
    @State private var mensajeAlerta = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                SectionHeader(title: "Agendar cita", subtitle: negocio.name)

                FieldCard(title: "Servicio") {
                    Picker("Servicio", selection: $servicioSeleccionadoId) {
                        ForEach(servicios) { servicio in
                            Text(servicio.name).tag(servicio.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(AppTheme.primary)
                }

                FieldCard(title: "Fecha") {
                    DatePicker(
                        "Selecciona una fecha",
                        selection: $fechaSeleccionada,
                        in: Date()...,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                    .tint(AppTheme.primary)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Horarios disponibles")
                        .font(.system(size: 18, weight: .bold, design: .rounded))

                if estaCargandoDisponibilidad {
                    ProgressView()
                        .tint(AppTheme.primary)
                } else if horasDisponibles.isEmpty {
                    Text(mensajeDisponibilidad)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)
                    } else {
                        let columnas = Array(repeating: GridItem(.flexible(), spacing: 10), count: 2)

                        LazyVGrid(columns: columnas, spacing: 10) {
                            ForEach(horasDisponibles, id: \.self) { hora in
                                Button {
                                    horaSeleccionada = hora
                                } label: {
                                    Text(hora)
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                        .foregroundStyle(horaSeleccionada == hora ? .white : AppTheme.textPrimary)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 46)
                                        .background(horaSeleccionada == hora ? AppTheme.primary : AppTheme.cardBackground)
                                        .cornerRadius(16)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                if estaGuardando {
                    ProgressView()
                        .tint(AppTheme.primary)
                }
            }
            .padding(20)
        }
        .background(AppTheme.background)
        .safeAreaInset(edge: .bottom) {
            VStack {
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
                if mensajeAlerta == "Cita confirmada" {
                    dismiss()
                }
            }
        } message: {
            Text(mensajeAlerta)
        }
        .task {
            servicioSeleccionadoId = servicios.first?.id ?? ""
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

        let duracion = servicios.first(where: { $0.id == servicioSeleccionadoId })?.durationMinutes ?? 30
        let generadas = generarHoras(
            apertura: horario.openTime,
            cierre: horario.closeTime,
            duracion: duracion
        )

        do {
            let ocupadas = try await SupabaseManager.shared.obtenerHorasOcupadas(
                negocioId: negocio.id,
                fecha: fechaSeleccionada
            )
            horasDisponibles = generadas
                .filter { !ocupadas.contains($0) }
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
            try await SupabaseManager.shared.crearCita(
                customerId: usuarioId,
                businessId: negocio.id,
                serviceId: servicioSeleccionadoId,
                fecha: fecha
            )

            mensajeAlerta = "Cita confirmada"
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
        return (weekday + 5) % 7
    }

    private func horarioDisponibleEnTiempoReal(_ hora: String, en fecha: Date) -> Bool {
        let cita = combinar(fecha: fecha, hora: hora)
        return cita > Date().addingTimeInterval(300)
    }

    private var mensajeDisponibilidad: String {
        let diaSeleccionado = diaDeNegocio(from: fechaSeleccionada)

        guard let horario = horarios.first(where: { $0.dayOfWeek == diaSeleccionado }) else {
            return "Ese negocio no tiene horario configurado para este dia."
        }

        if !horario.isAvailable {
            return "Ese dia el negocio no esta atendiendo."
        }

        return "No hay horarios disponibles para esa fecha."
    }
}
