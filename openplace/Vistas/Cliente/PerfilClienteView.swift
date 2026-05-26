import SwiftUI
import PhotosUI
import UIKit

struct PerfilClienteView: View {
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

                    Text(sesion.perfilActual?.fullName ?? "Usuario OpenPlace")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Datos personales")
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

                if sesion.estaCargando {
                    HStack {
                        Spacer()
                        ProgressView()
                            .tint(AppTheme.primary)
                        Spacer()
                    }
                }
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
                    await guardarPerfil()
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

    private func guardarPerfil() async {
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
