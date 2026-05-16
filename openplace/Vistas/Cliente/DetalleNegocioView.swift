import SwiftUI

struct DetalleNegocioView: View {
    let negocio: BusinessModel
    let esInvitado: Bool

    @State private var servicios: [BusinessService] = []
    @State private var horarios: [BusinessHour] = []
    @State private var estaCargando = false
    @State private var mensajeError: String?
    @State private var mostrarAcceso = false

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

                infoRow(icono: "location", texto: negocio.address)
                infoRow(icono: "phone", texto: negocio.phone)

                Divider()

                Text("Servicios")
                    .font(.system(size: 22, weight: .bold, design: .rounded))

                if estaCargando {
                    ProgressView()
                        .tint(AppTheme.primary)
                } else {
                    let activos = servicios.filter(\.isActive)

                    if activos.isEmpty {
                        Text("Este negocio aun no tiene servicios disponibles.")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(AppTheme.textSecondary)
                    } else {
                        ForEach(activos) { servicio in
                            AppointmentCard(
                                title: servicio.name,
                                subtitle: "\(servicio.durationMinutes) min | $\(Int(servicio.price)) MXN",
                                status: "Disponible"
                            )
                        }
                    }
                }

                Text("Horarios")
                    .font(.system(size: 22, weight: .bold, design: .rounded))

                if horarios.isEmpty {
                    Text("Este negocio aun no tiene horarios cargados.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    ForEach(horarios) { horario in
                        AppointmentCard(
                            title: horario.dayTitle,
                            subtitle: horario.scheduleText,
                            status: horario.isAvailable ? "Abierto" : "Cerrado",
                            accent: horario.isAvailable ? AppTheme.primary : AppTheme.danger
                        )
                    }
                }

                if let mensajeError {
                    Text(mensajeError)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.danger)
                }

                if esInvitado {
                    Button("Agendar cita") {
                        mostrarAcceso = true
                    }
                    .buttonStyle(PrimaryButtonStyle())
                } else {
                    NavigationLink {
                        AgendarCitaView(negocio: negocio, servicios: servicios.filter(\.isActive), horarios: horarios)
                    } label: {
                        Text("Agendar cita")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(servicios.filter(\.isActive).isEmpty || horarios.filter(\.isAvailable).isEmpty)
                }
            }
            .padding(20)
        }
        .background(AppTheme.background)
        .navigationTitle("Detalle")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $mostrarAcceso) {
            FlujoAccesoView()
        }
        .refreshable {
            servicios = []
            horarios = []
            await cargarDatos()
        }
        .task {
            await cargarDatos()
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
        } catch {
            servicios = MockData.services.filter { $0.businessId == negocio.id }
            horarios = MockData.businessHours.filter { $0.businessId == negocio.id }
            if servicios.isEmpty && horarios.isEmpty {
                mensajeError = "No fue posible cargar la informacion del negocio."
            }
        }

        estaCargando = false
    }
}
