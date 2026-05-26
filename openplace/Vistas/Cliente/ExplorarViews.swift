import SwiftUI

struct InicioView: View {
    @EnvironmentObject private var sesion: SessionViewModel

    let negocios: [BusinessModel]
    let categorias: [Category]
    let estaCargando: Bool
    let mensajeError: String?
    let esInvitado: Bool
    @State private var categoriaSeleccionadaId: String?

    private var saludoPrincipal: String {
        guard let nombre = primerNombreUsuario else {
            return "Buenas tardes"
        }

        return "Buenas tardes, \(nombre)"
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
                SectionHeader(
                    title: saludoPrincipal,
                    subtitle: esInvitado ? "Explora negocios y agenda cuando quieras." : "Descubre negocios y aparta tu siguiente cita."
                )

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
                                BusinessCard(business: negocio, slots: ["09:00 AM", "11:00 AM", "01:00 PM"])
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
