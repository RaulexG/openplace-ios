import SwiftUI
import PhotosUI
import UIKit

private enum TabNegocio: Hashable {
    case inicio
    case citas
    case servicios
    case horarios
    case perfil
}

struct BusinessTabView: View {
    @State private var tabSeleccionado: TabNegocio = .inicio

    var body: some View {
        TabView(selection: $tabSeleccionado) {
            NavigationStack {
                BusinessHomeView()
            }
            .tabItem {
                Label("Inicio", systemImage: "house")
            }
            .tag(TabNegocio.inicio)

            NavigationStack {
                BusinessAppointmentsView()
            }
            .tabItem {
                Label("Citas", systemImage: "calendar")
            }
            .tag(TabNegocio.citas)

            NavigationStack {
                BusinessServicesView()
            }
            .tabItem {
                Label("Servicios", systemImage: "list.bullet.rectangle")
            }
            .tag(TabNegocio.servicios)

            NavigationStack {
                BusinessHoursView()
            }
            .tabItem {
                Label("Horarios", systemImage: "clock")
            }
            .tag(TabNegocio.horarios)

            NavigationStack {
                PerfilNegocioView()
            }
            .tabItem {
                Label("Perfil", systemImage: "person.crop.circle")
            }
            .tag(TabNegocio.perfil)
        }
        .tint(AppTheme.primary)
    }
}

struct BusinessHomeView: View {
    @EnvironmentObject private var sesion: SessionViewModel

    @State private var negocio: BusinessModel?
    @State private var servicios: [BusinessService] = []
    @State private var horarios: [BusinessHour] = []

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                SectionHeader(title: "Panel del negocio", subtitle: "Resumen rapido de tu informacion principal")

                if let negocio {
                    BusinessCard(business: negocio, slots: Array(horarios.filter(\.isAvailable).map(\.openTime).prefix(3)))

                    HStack(spacing: 14) {
                        dashboardMetric(title: "Servicios activos", value: "\(servicios.filter(\.isActive).count)")
                        dashboardMetric(title: "Dias abiertos", value: "\(horarios.filter(\.isAvailable).count)")
                    }

                    NavigationLink("Editar informacion del negocio") {
                        EditarNegocioView(negocioBase: negocio) {
                            Task {
                                await cargarDatos()
                            }
                        }
                    }
                    .buttonStyle(SecondaryButtonStyle())
                } else {
                    AppointmentCard(title: "Sin negocio", subtitle: "Tu cuenta aun no tiene un negocio enlazado.", status: "Pendiente", accent: AppTheme.warning)
                }
            }
            .padding(20)
        }
        .background(AppTheme.background)
        .toolbar(.hidden, for: .navigationBar)
        .refreshable {
            await cargarDatos()
        }
        .task {
            await cargarDatos()
        }
    }

    private func dashboardMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.primary)
            Text(title)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func cargarDatos() async {
        guard let ownerId = sesion.usuarioActual?.id.uuidString else { return }

        do {
            negocio = try await SupabaseManager.shared.obtenerNegocioDelPropietario(propietarioId: ownerId)
            if let negocio {
                async let serviciosTask = SupabaseManager.shared.obtenerServicios(negocioId: negocio.id)
                async let horariosTask = SupabaseManager.shared.obtenerHorarios(negocioId: negocio.id)
                servicios = try await serviciosTask
                horarios = try await horariosTask
            }
        } catch {
            negocio = nil
        }
    }
}

struct BusinessAppointmentsView: View {
    @EnvironmentObject private var sesion: SessionViewModel

    @State private var negocio: BusinessModel?
    @State private var citas: [AppointmentModel] = []
    @State private var estaCargando = false
    @State private var mostrarHistorialCompleto = false
    @State private var mensajeAlerta: String?

    private var citasPendientes: [AppointmentModel] {
        citas
            .filter { $0.estadoVisualNegocio == .pendiente }
            .sorted { $0.appointmentDate < $1.appointmentDate }
    }

    private var citasDeHoy: [AppointmentModel] {
        citas
            .filter { $0.esDeHoy && $0.status == .confirmed }
            .sorted { $0.appointmentDate < $1.appointmentDate }
    }

    private var citasProximas: [AppointmentModel] {
        citas
            .filter {
                !$0.esDeHoy
                && !$0.isPast
                && $0.status == .confirmed
            }
            .sorted { $0.appointmentDate < $1.appointmentDate }
    }

    private var citasHistorial: [AppointmentModel] {
        citas
            .filter {
                $0.estadoVisualNegocio == .cancelada
                || $0.estadoVisualNegocio == .completada
                || $0.estadoVisualNegocio == .noAtendida
            }
            .sorted { $0.appointmentDate > $1.appointmentDate }
    }

    private var historialVisible: [AppointmentModel] {
        mostrarHistorialCompleto ? citasHistorial : Array(citasHistorial.prefix(6))
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                if estaCargando {
                    HStack {
                        Spacer()
                        ProgressView()
                            .tint(AppTheme.primary)
                        Spacer()
                    }
                }
                else if citasPendientes.isEmpty && citasDeHoy.isEmpty && citasProximas.isEmpty && citasHistorial.isEmpty {
                    AppointmentCard(
                        title: "Sin citas por ahora",
                        subtitle: "Cuando lleguen nuevas reservaciones apareceran aqui.",
                        status: "Vacio",
                        accent: AppTheme.textSecondary
                    )
                } else {
                    if !citasPendientes.isEmpty {
                        seccionCitasNegocio(
                            titulo: "Pendientes de aprobacion",
                            citas: citasPendientes
                        )
                    }

                    if !citasDeHoy.isEmpty {
                        seccionCitasNegocio(
                            titulo: "Agenda de hoy",
                            citas: citasDeHoy
                        )
                    }

                    if !citasProximas.isEmpty {
                        seccionCitasNegocio(
                            titulo: "Proximas",
                            citas: citasProximas
                        )
                    }

                    if !citasHistorial.isEmpty {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Text("Historial")
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundStyle(AppTheme.textPrimary)

                                Spacer()

                                HStack(spacing: 16) {
                                    if mostrarHistorialCompleto {
                                        Button("Ocultar") {
                                            withAnimation(.easeInOut(duration: 0.2)) {
                                                mostrarHistorialCompleto = false
                                            }
                                        }
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                        .foregroundStyle(AppTheme.textSecondary)
                                    }

                                    if citasHistorial.count > 6 && !mostrarHistorialCompleto {
                                        Button("Ver mas") {
                                            withAnimation(.easeInOut(duration: 0.2)) {
                                                mostrarHistorialCompleto = true
                                            }
                                        }
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                        .foregroundStyle(AppTheme.primary)
                                    }
                                }
                            }

                            LazyVStack(spacing: 14) {
                                ForEach(historialVisible) { cita in
                                    tarjetaCitaNegocio(cita)
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 28)
        }
        .background(AppTheme.background)
        .toolbar(.hidden, for: .navigationBar)
        .refreshable {
            await cargarCitas()
        }
        .alert("OpenPlace", isPresented: Binding(
            get: { mensajeAlerta != nil },
            set: { if !$0 { mensajeAlerta = nil } }
        )) {
            Button("Aceptar", role: .cancel) {
                mensajeAlerta = nil
            }
        } message: {
            Text(mensajeAlerta ?? "")
        }
        .task {
            await cargarCitas()
        }
    }

    private func seccionCitasNegocio(titulo: String, citas: [AppointmentModel]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(titulo)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.textPrimary)

            LazyVStack(spacing: 14) {
                ForEach(citas) { cita in
                    tarjetaCitaNegocio(cita)
                }
            }
        }
    }

    private func tarjetaCitaNegocio(_ cita: AppointmentModel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(cita.customerName ?? "Cliente reservado")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(AppTheme.textPrimary)

                    Text(cita.serviceName)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)

                    Text(cita.resumenHorarioNegocio)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                EstadoCitaBadgeNegocio(estado: cita.estadoVisualNegocio)
                    .alignmentGuide(.top) { dimension in
                        dimension[.top]
                    }
            }

            if cita.puedeGestionarseEnNegocio {
                HStack(spacing: 12) {
                    Button("Aceptar") {
                        Task {
                            await cambiarEstado(citaId: cita.id, estado: .confirmed)
                        }
                    }
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.primary)

                    Button("Cancelar") {
                        Task {
                            await cambiarEstado(citaId: cita.id, estado: .cancelled)
                        }
                    }
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.danger)
                }
            }
        }
        .padding(18)
        .background(AppTheme.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func cargarCitas() async {
        guard let ownerId = sesion.usuarioActual?.id.uuidString else { return }

        estaCargando = true
        mostrarHistorialCompleto = false

        do {
            negocio = try await SupabaseManager.shared.obtenerNegocioDelPropietario(propietarioId: ownerId)
            if let negocio {
                citas = try await SupabaseManager.shared.obtenerCitasNegocio(negocioId: negocio.id)
            } else {
                citas = []
            }
        } catch {
            citas = []
        }

        estaCargando = false
    }

    private func cambiarEstado(citaId: String, estado: AppointmentStatus) async {
        estaCargando = true
        do {
            try await SupabaseManager.shared.actualizarEstadoCita(citaId: citaId, estado: estado)
            mensajeAlerta = estado == .confirmed ? "La cita fue aceptada." : "La cita fue cancelada."
            await cargarCitas()
        } catch {
            mensajeAlerta = (error as? LocalizedError)?.errorDescription ?? "No se pudo actualizar la cita."
            estaCargando = false
        }
    }
}

private enum EstadoVisualCitaNegocio {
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
}

private struct EstadoCitaBadgeNegocio: View {
    let estado: EstadoVisualCitaNegocio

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
    var esDeHoy: Bool {
        Calendar.current.isDateInToday(appointmentDate)
    }

    var resumenHorarioNegocio: String {
        if esDeHoy {
            return "Hoy | \(timeText)"
        }

        let manana = Calendar.current.date(byAdding: .day, value: 1, to: Date())
        if let manana, Calendar.current.isDate(appointmentDate, inSameDayAs: manana) {
            return "Manana | \(timeText)"
        }

        return "\(dateText) | \(timeText)"
    }

    var estadoVisualNegocio: EstadoVisualCitaNegocio {
        switch status {
        case .cancelled:
            return .cancelada
        case .confirmed:
            return isPast ? .completada : .aceptada
        case .pending:
            return isPast ? .noAtendida : .pendiente
        }
    }

    var puedeGestionarseEnNegocio: Bool {
        !isPast && status == .pending
    }
}

struct BusinessServicesView: View {
    @EnvironmentObject private var sesion: SessionViewModel

    @State private var negocio: BusinessModel?
    @State private var servicios: [BusinessService] = []
    @State private var mostrarEditor = false
    @State private var servicioSeleccionado: BusinessService?

    var body: some View {
        List {
            ForEach(servicios) { servicio in
                Button {
                    servicioSeleccionado = servicio
                    mostrarEditor = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(servicio.name)
                                .font(.system(size: 17, weight: .semibold, design: .rounded))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("\(servicio.durationMinutes) min | $\(Int(servicio.price)) MXN")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(AppTheme.textSecondary)
                        }

                        Spacer()
                        Text(servicio.isActive ? "Activo" : "Pausado")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(servicio.isActive ? AppTheme.primary : AppTheme.warning)
                    }
                }
                .buttonStyle(.plain)
                .listRowBackground(AppTheme.cardBackground)
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .navigationTitle("Servicios")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await cargarServicios()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    servicioSeleccionado = nil
                    mostrarEditor = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $mostrarEditor) {
            if let negocio {
                EditorServicioView(
                    negocioId: negocio.id,
                    servicio: servicioSeleccionado
                ) {
                    Task {
                        await cargarServicios()
                    }
                }
                .presentationDetents([.fraction(0.52)])
                .presentationDragIndicator(.visible)
            } else {
                EmptyView()
            }
        }
        .task {
            await cargarServicios()
        }
    }

    private func cargarServicios() async {
        guard let ownerId = sesion.usuarioActual?.id.uuidString else { return }

        do {
            negocio = try await SupabaseManager.shared.obtenerNegocioDelPropietario(propietarioId: ownerId)
            if let negocio {
                servicios = try await SupabaseManager.shared.obtenerServicios(negocioId: negocio.id)
            } else {
                servicios = []
            }
        } catch {
            servicios = []
        }
    }
}

struct BusinessHoursView: View {
    @EnvironmentObject private var sesion: SessionViewModel

    @State private var negocio: BusinessModel?
    @State private var horarios: [BusinessHour] = []
    @State private var horarioSeleccionado: BusinessHour?
    @State private var mostrarEditor = false

    var body: some View {
        List {
            ForEach(horarios) { horario in
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(horario.dayTitle)
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(horario.scheduleText)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Spacer()
                    Text(horario.isAvailable ? "Abierto" : "Cerrado")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(horario.isAvailable ? AppTheme.primary : AppTheme.danger)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    horarioSeleccionado = horario
                    mostrarEditor = true
                }
                .listRowBackground(AppTheme.cardBackground)
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .navigationTitle("Horarios")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await cargarHorarios()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    horarioSeleccionado = nil
                    mostrarEditor = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $mostrarEditor) {
            if let negocio {
                EditorHorarioView(
                    negocioId: negocio.id,
                    horario: horarioSeleccionado
                ) {
                    Task {
                        await cargarHorarios()
                    }
                }
                .presentationDetents([.fraction(0.6)])
                .presentationDragIndicator(.visible)
            } else {
                EmptyView()
            }
        }
        .task {
            await cargarHorarios()
        }
    }

    private func cargarHorarios() async {
        guard let ownerId = sesion.usuarioActual?.id.uuidString else { return }

        do {
            negocio = try await SupabaseManager.shared.obtenerNegocioDelPropietario(propietarioId: ownerId)
            if let negocio {
                horarios = try await SupabaseManager.shared.obtenerHorarios(negocioId: negocio.id)
            } else {
                horarios = []
            }
        } catch {
            horarios = []
        }
    }
}

struct PerfilNegocioView: View {
    @EnvironmentObject private var sesion: SessionViewModel

    @State private var nombre = ""
    @State private var telefono = ""
    @State private var nombreOriginal = ""
    @State private var telefonoOriginal = ""
    @State private var mostrarAlerta = false
    @State private var mensajeAlerta = ""
    @State private var fotoSeleccionada: PhotosPickerItem?
    @State private var imagenSeleccionada: Data?
    @State private var mostrarConfirmacionGuardado = false
    @State private var estaEditando = false

    private var hayCambiosPendientes: Bool {
        nombre != nombreOriginal || telefono != telefonoOriginal || imagenSeleccionada != nil
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 12) {
                    avatarEditable

                    Text(sesion.perfilActual?.fullName ?? "Cuenta negocio")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Datos de la cuenta")
                            .font(.system(size: 18, weight: .bold, design: .rounded))

                        Spacer()

                        Button(estaEditando ? "Editando" : "Editar") {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                estaEditando = true
                            }
                        }
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(AppTheme.primary)
                        .disabled(estaEditando)
                    }

                    AppTextField(title: "Nombre completo", text: $nombre, icon: "person")
                        .disabled(!estaEditando)
                        .opacity(estaEditando ? 1 : 0.78)
                    AppTextField(title: "Telefono", text: $telefono, icon: "phone", keyboard: .phonePad)
                        .disabled(!estaEditando)
                        .opacity(estaEditando ? 1 : 0.78)

                    AppTextField(title: "Correo electronico", text: .constant(sesion.perfilActual?.email ?? ""), icon: "envelope")
                        .disabled(true)
                        .opacity(0.78)
                }

                if estaEditando {
                    HStack(spacing: 12) {
                        Button("Cancelar") {
                            cancelarEdicion()
                        }
                        .buttonStyle(SecondaryButtonStyle())

                        Button("Guardar") {
                            mostrarConfirmacionGuardado = true
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(
                            sesion.estaCargando
                            || nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            || !hayCambiosPendientes
                        )
                    }
                }

                Button("Cerrar sesion") {
                    Task {
                        await sesion.cerrarSesion()
                    }
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            .padding(20)
        }
        .background(AppTheme.background)
        .toolbar(.hidden, for: .navigationBar)
        .alert("OpenPlace", isPresented: $mostrarAlerta) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(mensajeAlerta)
        }
        .alert("Guardar cambios", isPresented: $mostrarConfirmacionGuardado) {
            Button("Cancelar", role: .cancel) {}
            Button("Guardar") {
                Task {
                    let guardado = await sesion.actualizarPerfil(
                        nombre: nombre,
                        telefono: telefono,
                        imageData: imagenSeleccionada
                    )
                    if guardado {
                        imagenSeleccionada = nil
                        nombreOriginal = nombre
                        telefonoOriginal = telefono
                        estaEditando = false
                    }
                    if guardado {
                        mensajeAlerta = sesion.mensajeAviso ?? "Perfil actualizado"
                    } else {
                        mensajeAlerta = sesion.mensajeError ?? "No se pudo guardar tu perfil"
                    }
                    mostrarAlerta = true
                }
            }
        } message: {
            Text("Se guardaran los cambios de tu perfil.")
        }
        .onAppear {
            sincronizarFormulario()
        }
        .onChange(of: sesion.perfilActual?.id) { _, _ in
            sincronizarFormulario()
        }
        .onChange(of: sesion.estaAutenticado) { _, autenticado in
            if !autenticado {
                nombre = ""
                telefono = ""
                nombreOriginal = ""
                telefonoOriginal = ""
                imagenSeleccionada = nil
                fotoSeleccionada = nil
                estaEditando = false
                mostrarConfirmacionGuardado = false
            }
        }
        .onChange(of: fotoSeleccionada) { _, nuevaFoto in
            Task {
                if let data = try? await nuevaFoto?.loadTransferable(type: Data.self) {
                    imagenSeleccionada = data
                    estaEditando = true
                }
            }
        }
    }

    private func cancelarEdicion() {
        nombre = nombreOriginal
        telefono = telefonoOriginal
        imagenSeleccionada = nil
        fotoSeleccionada = nil
        estaEditando = false
    }

    private func sincronizarFormulario() {
        nombre = sesion.perfilActual?.fullName ?? ""
        telefono = sesion.perfilActual?.phone ?? ""
        nombreOriginal = nombre
        telefonoOriginal = telefono
    }

    private var avatarEditable: some View {
        VStack(alignment: .leading, spacing: 12) {
            Group {
                if let imagenSeleccionada, let uiImage = UIImage(data: imagenSeleccionada) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 92, height: 92)
                        .clipShape(Circle())
                } else {
                    AvatarView(profile: sesion.perfilActual)
                }
            }

            if estaEditando {
                PhotosPicker(selection: $fotoSeleccionada, matching: .images) {
                    Text("Cambiar foto")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(AppTheme.primary)
                }
            }
        }
    }
}

struct EditarNegocioView: View {
    @Environment(\.dismiss) private var dismiss

    let negocioBase: BusinessModel
    let onSave: () -> Void

    @State private var categorias: [Category] = []
    @State private var nombre: String
    @State private var descripcion: String
    @State private var direccion: String
    @State private var ciudad: String
    @State private var telefono: String
    @State private var categoriaId: String
    @State private var mostrarActivo: Bool
    @State private var guardando = false
    @State private var mensajeError: String?
    @State private var mensajeAviso: String?
    @State private var fotoSeleccionada: PhotosPickerItem?
    @State private var imagenSeleccionada: Data?
    @State private var imagenTemporal: Data?
    @State private var mostrarConfirmacionFoto = false

    init(negocioBase: BusinessModel, onSave: @escaping () -> Void) {
        self.negocioBase = negocioBase
        self.onSave = onSave
        _nombre = State(initialValue: negocioBase.name)
        _descripcion = State(initialValue: negocioBase.description)
        _direccion = State(initialValue: negocioBase.address)
        _ciudad = State(initialValue: negocioBase.city)
        _telefono = State(initialValue: negocioBase.phone)
        _categoriaId = State(initialValue: negocioBase.categoryId)
        _mostrarActivo = State(initialValue: negocioBase.isActive)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                vistaImagen
                AppTextField(title: "Nombre", text: $nombre, icon: "building.2")
                AppTextField(title: "Descripcion", text: $descripcion, icon: "text.alignleft")
                AppTextField(title: "Direccion", text: $direccion, icon: "location")
                AppTextField(title: "Ciudad", text: $ciudad, icon: "mappin.and.ellipse")
                AppTextField(title: "Telefono", text: $telefono, icon: "phone", keyboard: .phonePad)

                FieldCard(title: "Categoria") {
                    Picker("Categoria", selection: $categoriaId) {
                        ForEach(categorias) { categoria in
                            Text(categoria.name).tag(categoria.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(AppTheme.primary)
                }

                Button(mostrarActivo ? "Negocio visible" : "Negocio pausado") {
                    mostrarActivo.toggle()
                }
                .buttonStyle(SecondaryButtonStyle())

                Button("Guardar negocio") {
                    Task {
                        await guardar()
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(guardando || nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let mensajeError {
                    Text(mensajeError)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.danger)
                }

                if let mensajeAviso {
                    Text(mensajeAviso)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.warning)
                }
            }
            .padding(20)
        }
        .background(AppTheme.background)
        .navigationTitle("Editar negocio")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            categorias = (try? await SupabaseManager.shared.obtenerCategorias()) ?? MockData.categories
        }
        .alert("Cambiar imagen", isPresented: $mostrarConfirmacionFoto) {
            Button("Cancelar", role: .cancel) {
                imagenTemporal = nil
                fotoSeleccionada = nil
            }
            Button("Usar imagen") {
                imagenSeleccionada = imagenTemporal
                imagenTemporal = nil
                fotoSeleccionada = nil
            }
        } message: {
            Text("Se selecciono una nueva imagen para el negocio. Podras guardarla cuando confirmes los cambios.")
        }
        .onChange(of: fotoSeleccionada) { _, nuevaFoto in
            Task {
                if let data = try? await nuevaFoto?.loadTransferable(type: Data.self) {
                    imagenTemporal = data
                    mostrarConfirmacionFoto = true
                }
            }
        }
    }

    private func guardar() async {
        guardando = true
        mensajeError = nil
        mensajeAviso = nil

        var imageURL: String? = negocioBase.imageURL
        if let imagenSeleccionada {
            LocalImageStore.shared.guardarImagenNegocio(
                negocioId: negocioBase.id,
                data: imagenSeleccionada
            )

            do {
                imageURL = try await SupabaseManager.shared.subirImagenNegocio(
                    negocioId: negocioBase.id,
                    data: imagenSeleccionada
                )
            } catch {
                let detalle = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                mensajeAviso = "Se guardara la informacion, pero la imagen no pudo actualizarse. \(detalle)"
            }
        }

        let negocioActualizado = BusinessModel(
            id: negocioBase.id,
            ownerId: negocioBase.ownerId,
            categoryId: categoriaId,
            name: nombre,
            categoryName: categorias.first(where: { $0.id == categoriaId })?.name ?? negocioBase.categoryName,
            city: ciudad,
            address: direccion,
            description: descripcion,
            phone: telefono,
            imageURL: imageURL,
            imageName: negocioBase.imageName,
            rating: negocioBase.rating,
            isActive: mostrarActivo
        )

        do {
            try await SupabaseManager.shared.actualizarNegocio(negocioActualizado)
            onSave()
            dismiss()
        } catch {
            mensajeError = (error as? LocalizedError)?.errorDescription ?? "No se pudo guardar el negocio."
        }

        guardando = false
    }

    private var vistaImagen: some View {
        VStack(alignment: .leading, spacing: 12) {
            Group {
                if let imagenSeleccionada, let uiImage = UIImage(data: imagenSeleccionada) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    BusinessImageView(business: negocioPreview, height: 180)
                }
            }
            .frame(height: 180)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

            PhotosPicker(selection: $fotoSeleccionada, matching: .images) {
                Text("Cambiar imagen")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.primary)
            }
        }
    }

    private var negocioPreview: BusinessModel {
        BusinessModel(
            id: negocioBase.id,
            ownerId: negocioBase.ownerId,
            categoryId: negocioBase.categoryId,
            name: negocioBase.name,
            categoryName: negocioBase.categoryName,
            city: negocioBase.city,
            address: negocioBase.address,
            description: negocioBase.description,
            phone: negocioBase.phone,
            imageURL: negocioBase.imageURL,
            imageName: negocioBase.imageName,
            rating: negocioBase.rating,
            isActive: negocioBase.isActive
        )
    }
}

struct EditorServicioView: View {
    @Environment(\.dismiss) private var dismiss

    let negocioId: String
    let servicio: BusinessService?
    let onSave: () -> Void

    @State private var nombre = ""
    @State private var duracion = "30"
    @State private var precio = "0"
    @State private var estaActivo = true
    @State private var guardando = false
    @State private var mensajeError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    AppTextField(title: "Nombre del servicio", text: $nombre, icon: "scissors")
                    AppTextField(title: "Duracion en minutos", text: $duracion, icon: "clock", keyboard: .numberPad)
                    AppTextField(title: "Precio", text: $precio, icon: "dollarsign", keyboard: .decimalPad)

                    Button(estaActivo ? "Servicio activo" : "Servicio pausado") {
                        estaActivo.toggle()
                    }
                    .buttonStyle(SecondaryButtonStyle())

                    Button("Guardar servicio") {
                        Task {
                            await guardar()
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(guardando || nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    if let mensajeError {
                        Text(mensajeError)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(AppTheme.danger)
                    }
                }
                .padding(20)
            }
            .background(AppTheme.background)
            .navigationTitle(servicio == nil ? "Nuevo servicio" : "Editar servicio")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                nombre = servicio?.name ?? ""
                duracion = servicio.map { String($0.durationMinutes) } ?? "30"
                precio = servicio.map { String(Int($0.price)) } ?? "0"
                estaActivo = servicio?.isActive ?? true
            }
        }
    }

    private func guardar() async {
        guard let duracionInt = Int(duracion), let precioDouble = Double(precio) else {
            mensajeError = "Revisa la duracion y el precio."
            return
        }

        guardando = true
        mensajeError = nil

        do {
            try await SupabaseManager.shared.guardarServicio(
                negocioId: negocioId,
                servicioId: servicio?.id,
                nombre: nombre,
                duracion: duracionInt,
                precio: precioDouble,
                estaActivo: estaActivo
            )
            onSave()
            dismiss()
        } catch {
            mensajeError = (error as? LocalizedError)?.errorDescription ?? "No se pudo guardar el servicio."
        }

        guardando = false
    }
}

struct EditorHorarioView: View {
    @Environment(\.dismiss) private var dismiss

    let negocioId: String
    let horario: BusinessHour?
    let onSave: () -> Void

    @State private var dia = 1
    @State private var apertura = "09:00 AM"
    @State private var cierre = "06:00 PM"
    @State private var estaDisponible = true
    @State private var mensajeError: String?

    private let dias = [
        (0, "Domingo"),
        (1, "Lunes"),
        (2, "Martes"),
        (3, "Miercoles"),
        (4, "Jueves"),
        (5, "Viernes"),
        (6, "Sabado")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Dia")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(AppTheme.textSecondary)

                        LazyVGrid(
                            columns: [
                                GridItem(.adaptive(minimum: 88), spacing: 10)
                            ],
                            spacing: 10
                        ) {
                            ForEach(dias, id: \.0) { item in
                                Button {
                                    dia = item.0
                                } label: {
                                    VStack(spacing: 4) {
                                        Text(abreviaturaDia(item.1))
                                            .font(.system(size: 12, weight: .bold, design: .rounded))
                                            .foregroundStyle(dia == item.0 ? Color.white.opacity(0.88) : AppTheme.textSecondary)

                                        Text(item.1)
                                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                                            .foregroundStyle(dia == item.0 ? .white : AppTheme.textPrimary)
                                            .lineLimit(1)
                                    }
                                        .frame(maxWidth: .infinity, minHeight: 68)
                                        .padding(.horizontal, 8)
                                        .background(dia == item.0 ? AppTheme.primary : AppTheme.cardBackground)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .stroke(dia == item.0 ? AppTheme.primary : AppTheme.border, lineWidth: 1)
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    AppTextField(title: "Hora de apertura", text: $apertura, icon: "sun.max")
                    AppTextField(title: "Hora de cierre", text: $cierre, icon: "moon")

                    Button(estaDisponible ? "Dia disponible" : "Dia cerrado") {
                        estaDisponible.toggle()
                    }
                    .buttonStyle(SecondaryButtonStyle())

                    Button("Guardar horario") {
                        Task {
                            await guardar()
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())

                    if let mensajeError {
                        Text(mensajeError)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(AppTheme.danger)
                    }
                }
                .padding(20)
            }
            .background(AppTheme.background)
            .navigationTitle("Editar horario")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                dia = horario?.dayOfWeek ?? 1
                apertura = horario?.openTime ?? "09:00 AM"
                cierre = horario?.closeTime ?? "06:00 PM"
                estaDisponible = horario?.isAvailable ?? true
            }
        }
    }

    private func guardar() async {
        if estaDisponible, apertura == cierre {
            mensajeError = "La hora de cierre debe ser posterior a la de apertura."
            return
        }

        do {
            try await SupabaseManager.shared.guardarHorario(
                negocioId: negocioId,
                horarioId: horario?.id,
                dia: dia,
                apertura: apertura,
                cierre: cierre,
                estaDisponible: estaDisponible
            )
            onSave()
            dismiss()
        } catch {
            mensajeError = (error as? LocalizedError)?.errorDescription ?? "No se pudo guardar el horario."
        }
    }

    private func abreviaturaDia(_ dia: String) -> String {
        switch dia {
        case "Domingo":
            return "DOM"
        case "Lunes":
            return "LUN"
        case "Martes":
            return "MAR"
        case "Miercoles":
            return "MIE"
        case "Jueves":
            return "JUE"
        case "Viernes":
            return "VIE"
        case "Sabado":
            return "SAB"
        default:
            return ""
        }
    }
}
