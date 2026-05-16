import SwiftUI

struct InicioView: View {
    let negocios: [BusinessModel]
    let categorias: [Category]
    let estaCargando: Bool
    let mensajeError: String?
    let esInvitado: Bool

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                SectionHeader(
                    title: "Buenas tardes",
                    subtitle: esInvitado ? "Explora negocios y agenda cuando quieras." : "Descubre negocios y aparta tu siguiente cita."
                )

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(categorias) { categoria in
                            Label(categoria.name, systemImage: categoria.icon)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(AppTheme.cardBackground)
                                .clipShape(Capsule())
                        }
                    }
                }

                if estaCargando {
                    HStack {
                        Spacer()
                        ProgressView()
                            .tint(AppTheme.primary)
                        Spacer()
                    }
                    .padding(.top, 30)
                } else {
                    ForEach(negocios) { negocio in
                        NavigationLink {
                            DetalleNegocioView(negocio: negocio, esInvitado: esInvitado)
                        } label: {
                            BusinessCard(business: negocio, slots: ["09:00 AM", "11:00 AM", "01:00 PM"])
                        }
                        .buttonStyle(.plain)
                    }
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
        .navigationTitle("Inicio")
        .navigationBarTitleDisplayMode(.inline)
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
