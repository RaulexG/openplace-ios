import SwiftUI

struct InicioView: View {
    @EnvironmentObject private var sesion: SessionViewModel
    @ObservedObject private var notificationStore = InAppNotificationStore.shared

    let negocios: [BusinessModel]
    let categorias: [Category]
    let horariosResumenPorNegocio: [String: [String]]
    let estaCargando: Bool
    let mensajeError: String?
    let esInvitado: Bool
    @State private var categoriaSeleccionadaId: String?
    @State private var mostrarNotificaciones = false

    private var saludoPrincipal: String {
        guard let nombre = primerNombreUsuario else {
            return "Bienvenido"
        }

        return "Bienvenido, \(nombre)"
    }

    private var primerNombreUsuario: String? {
        guard sesion.estaAutenticado else { return nil }

        let nombreCompleto = sesion.perfilActual?.fullName
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        guard !nombreCompleto.isEmpty else { return nil }

        return nombreCompleto
            .components(separatedBy: .whitespacesAndNewlines)
            .first { !$0.isEmpty }
    }

    private var negociosFiltrados: [BusinessModel] {
        guard let categoriaSeleccionadaId else { return negocios }
        return negocios.filter { $0.categoryId == categoriaSeleccionadaId }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                encabezadoInicio

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        chipCategoria(
                            titulo: "Todos",
                            icono: nil,
                            estaActiva: categoriaSeleccionadaId == nil
                        ) {
                            categoriaSeleccionadaId = nil
                        }

                        ForEach(categorias) { categoria in
                            chipCategoria(
                                titulo: categoria.name,
                                icono: categoria.icon,
                                estaActiva: categoriaSeleccionadaId == categoria.id
                            ) {
                                categoriaSeleccionadaId = categoria.id
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 2)
                }
                .frame(height: 56)
                .background(AppTheme.background)
                .contentShape(Rectangle())
                .zIndex(2)

                if estaCargando {
                    HStack {
                        Spacer()
                        ProgressView()
                            .tint(AppTheme.primary)
                        Spacer()
                    }
                    .padding(.top, 30)
                } else if negociosFiltrados.isEmpty {
                    Text("No hay negocios para esa categoria.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    LazyVStack(spacing: 16) {
                        ForEach(negociosFiltrados) { negocio in
                            NavigationLink {
                                DetalleNegocioView(negocio: negocio, esInvitado: esInvitado)
                            } label: {
                                BusinessCard(
                                    business: negocio,
                                    slots: horariosResumenPorNegocio[negocio.id] ?? []
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .zIndex(0)
                }

                if let mensajeError {
                    Text(mensajeError)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.danger)
                }
            }
            .padding(20)
            .padding(.bottom, 20)
        }
        .background(AppTheme.background)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $mostrarNotificaciones) {
            BandejaNotificacionesView()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private var encabezadoInicio: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(saludoPrincipal)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)

                Text(esInvitado ? "Explora negocios y agenda cuando quieras." : "Descubre negocios y aparta tu siguiente cita.")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer(minLength: 0)

            Button {
                mostrarNotificaciones = true
            } label: {
                ZStack(alignment: .topTrailing) {
                    Circle()
                        .fill(AppTheme.cardBackground)
                        .frame(width: 56, height: 56)
                        .shadow(color: Color.black.opacity(0.05), radius: 14, y: 8)
                        .overlay {
                            Image(systemName: "bell")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(AppTheme.textPrimary)
                        }

                    if notificationStore.unreadCount > 0 {
                        Text("\(min(notificationStore.unreadCount, 9))")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(minWidth: 22, minHeight: 22)
                            .background(AppTheme.danger)
                            .clipShape(Circle())
                            .overlay(
                                Circle()
                                    .stroke(AppTheme.cardBackground, lineWidth: 2)
                            )
                            .offset(x: 4, y: -2)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Notificaciones")
        }
    }

    private func chipCategoria(
        titulo: String,
        icono: String?,
        estaActiva: Bool,
        accion: @escaping () -> Void
    ) -> some View {
        Group {
            if let icono {
                Label(titulo, systemImage: icono)
            } else {
                Text(titulo)
            }
        }
        .font(.system(size: 13, weight: .semibold, design: .rounded))
        .foregroundStyle(estaActiva ? .white : AppTheme.textPrimary)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(estaActiva ? AppTheme.primary : AppTheme.cardBackground)
        .clipShape(Capsule())
        .contentShape(Capsule())
        .highPriorityGesture(
            TapGesture().onEnded {
                accion()
            }
        )
    }
}

enum FiltroNotificaciones: String, CaseIterable, Identifiable {
    case todas
    case noLeidas

    var id: String { rawValue }

    var title: String {
        switch self {
        case .todas:
            return "Todas"
        case .noLeidas:
            return "No leidas"
        }
    }
}

struct BandejaNotificacionesView: View {
    @ObservedObject private var notificationStore = InAppNotificationStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var filtroSeleccionado: FiltroNotificaciones = .todas

    private var itemsFiltrados: [InAppNotificationItem] {
        switch filtroSeleccionado {
        case .todas:
            return notificationStore.items
        case .noLeidas:
            return notificationStore.items.filter { !$0.isRead }
        }
    }

    private var itemsDeHoy: [InAppNotificationItem] {
        itemsFiltrados.filter { Calendar.current.isDateInToday($0.createdAt) }
    }

    private var itemsDeAyer: [InAppNotificationItem] {
        itemsFiltrados.filter { Calendar.current.isDateInYesterday($0.createdAt) }
    }

    private var itemsAnteriores: [InAppNotificationItem] {
        itemsFiltrados.filter {
            !Calendar.current.isDateInToday($0.createdAt)
            && !Calendar.current.isDateInYesterday($0.createdAt)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(AppTheme.textSecondary.opacity(0.25))
                .frame(width: 54, height: 6)
                .padding(.top, 10)
                .padding(.bottom, 12)

            encabezadoBandeja

            if itemsFiltrados.isEmpty {
                estadoVacio
            } else {
                VStack(spacing: 0) {
                    filtroTabs
                        .padding(.horizontal, 20)
                        .padding(.bottom, 10)

                    List {
                        if !itemsDeHoy.isEmpty {
                            Section {
                                ForEach(itemsDeHoy) { item in
                                    filaNotificacion(item)
                                }
                            } header: {
                                encabezadoSeccion("Hoy")
                            }
                        }

                        if !itemsDeAyer.isEmpty {
                            Section {
                                ForEach(itemsDeAyer) { item in
                                    filaNotificacion(item)
                                }
                            } header: {
                                encabezadoSeccion("Ayer")
                            }
                        }

                        if !itemsAnteriores.isEmpty {
                            Section {
                                ForEach(itemsAnteriores) { item in
                                    filaNotificacion(item)
                                }
                            } header: {
                                encabezadoSeccion("Anteriores")
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                    .background(AppTheme.background)
                }
            }
        }
        .background(AppTheme.background)
        .onAppear {
            notificationStore.marcarTodasComoLeidas()
        }
    }

    private var encabezadoBandeja: some View {
        HStack(spacing: 12) {
            Button("Cerrar") {
                dismiss()
            }
            .font(.system(size: 15, weight: .medium, design: .rounded))
            .foregroundStyle(AppTheme.textSecondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(AppTheme.cardBackground)
            .clipShape(Capsule())

            Spacer()

            Text("Notificaciones")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)

            Spacer()

            HStack(spacing: 10) {
                if !notificationStore.items.isEmpty {
                    Button("Leidas") {
                        notificationStore.marcarTodasComoLeidas()
                    }
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.primary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(AppTheme.primarySoft.opacity(0.75))
                    .clipShape(Capsule())

                    Button {
                        Task {
                            await notificationStore.eliminarTodas()
                        }
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(AppTheme.danger)
                    }
                } else {
                    Color.clear
                        .frame(width: 28, height: 28)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 18)
    }

    private var filtroTabs: some View {
        HStack(spacing: 0) {
            ForEach(FiltroNotificaciones.allCases) { filtro in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        filtroSeleccionado = filtro
                    }
                } label: {
                    Text(filtro.title)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(filtroSeleccionado == filtro ? AppTheme.textPrimary : AppTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            Group {
                                if filtroSeleccionado == filtro {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(AppTheme.cardBackground)
                                        .shadow(color: Color.black.opacity(0.05), radius: 8, y: 4)
                                }
                            }
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(AppTheme.border.opacity(0.75))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func encabezadoSeccion(_ titulo: String) -> some View {
        Text(titulo)
            .font(.system(size: 22, weight: .bold, design: .rounded))
            .foregroundStyle(AppTheme.textPrimary)
            .textCase(nil)
    }

    private func filaNotificacion(_ item: InAppNotificationItem) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Circle()
                .fill(item.isRead ? Color.clear : AppTheme.primary)
                .frame(width: 10, height: 10)
                .padding(.top, 8)

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    Text(item.title)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.textPrimary)

                    Spacer(minLength: 8)

                    Text(formatoHora(item.createdAt))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary.opacity(0.82))
                }

                Text(item.message)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if muestraVerDetalles(item) {
                    Text("Ver detalles")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(AppTheme.primary)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 8)
        .listRowBackground(AppTheme.cardBackground)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                notificationStore.eliminarNotificacion(id: item.id)
            } label: {
                Label("Eliminar", systemImage: "trash")
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            notificationStore.marcarComoLeida(id: item.id)
        }
    }

    private var estadoVacio: some View {
        VStack(spacing: 16) {
            filtroTabs
                .padding(.horizontal, 20)
                .padding(.top, 4)

            Spacer(minLength: 12)

            VStack(alignment: .leading, spacing: 8) {
                ZStack {
                    Circle()
                        .fill(AppTheme.primarySoft)
                        .frame(width: 92, height: 92)

                    Image(systemName: "bell.slash")
                        .font(.system(size: 34, weight: .regular))
                        .foregroundStyle(AppTheme.primary)
                }
            }

            Text("Aun no tienes notificaciones.")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.textPrimary)

            Text("Aqui veras recordatorios de citas y cambios importantes en tus reservaciones.")
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 32)
    }

    private func formatoFecha(_ fecha: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.unitsStyle = .full
        return formatter.localizedString(for: fecha, relativeTo: Date())
    }

    private func formatoHora(_ fecha: Date) -> String {
        if Calendar.current.isDateInToday(fecha) {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "es_MX")
            formatter.dateFormat = "HH:mm"
            return formatter.string(from: fecha)
        }

        if Calendar.current.isDateInYesterday(fecha) {
            return "Ayer"
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "d MMM"
        return formatter.string(from: fecha)
    }

    private func muestraVerDetalles(_ item: InAppNotificationItem) -> Bool {
        let titulo = item.title.lowercased()
        return titulo.contains("aceptada") || titulo.contains("confirmada")
    }
}

struct BuscarView: View {
    let negocios: [BusinessModel]
    let esInvitado: Bool

    @State private var textoBusqueda = ""

    private var negociosFiltrados: [BusinessModel] {
        let texto = textoBusqueda.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !texto.isEmpty else { return negocios }

        return negocios.filter {
            $0.name.localizedCaseInsensitiveContains(texto)
            || $0.categoryName.localizedCaseInsensitiveContains(texto)
            || $0.city.localizedCaseInsensitiveContains(texto)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                SectionHeader(title: "Buscar", subtitle: "Encuentra tu proximo lugar")

                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(AppTheme.primary)

                    TextField("Buscar negocios", text: $textoBusqueda)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                }
                .padding(.horizontal, 16)
                .frame(height: 52)
                .background(AppTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                ForEach(negociosFiltrados) { negocio in
                    NavigationLink {
                        DetalleNegocioView(negocio: negocio, esInvitado: esInvitado)
                    } label: {
                        CompactBusinessRow(business: negocio)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .background(AppTheme.background)
        .navigationTitle("Buscar")
        .navigationBarTitleDisplayMode(.inline)
    }
}
