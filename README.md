# OpenPlace

OpenPlace es una aplicacion iOS desarrollada con SwiftUI para descubrir negocios de servicios, consultar su informacion y gestionar citas desde una experiencia pensada tanto para clientes como para propietarios.

El proyecto combina una interfaz moderna con una capa de datos conectada a Supabase para autenticacion, perfiles, negocios, servicios, horarios y citas. La aplicacion cambia su flujo principal segun el rol autenticado, mostrando una experiencia de exploracion para clientes y un panel de administracion para negocios.

## Vista general

OpenPlace organiza la experiencia en dos recorridos principales:

- Cliente: explorar negocios, buscar por nombre o categoria, revisar detalle del negocio y gestionar citas.
- Negocio: consultar el panel principal, administrar servicios, horarios, citas y la informacion del perfil o negocio.

La app tambien permite navegacion como invitado para explorar contenido publico y protege las secciones que requieren autenticacion, como citas y perfil.

## Funcionalidades actuales

- Autenticacion con correo y contrasena mediante Supabase.
- Registro de usuarios y carga de perfil actual.
- Deteccion de rol de usuario para mostrar flujo de cliente o negocio.
- Carga de categorias y negocios desde base de datos.
- Busqueda local de negocios por nombre, categoria o ciudad.
- Vista detalle de negocio.
- Consulta de servicios y horarios del negocio.
- Consulta y gestion de citas para clientes y propietarios.
- Actualizacion de perfil con soporte para avatar.
- Uso de datos mock como respaldo visual cuando la carga inicial aun no esta disponible.

## Stack tecnico

- Swift
- SwiftUI
- Xcode
- Supabase
- Swift Package Manager

Dependencia principal:

- `supabase-swift` `2.46.0`

## Requisitos

- macOS con Xcode compatible con iOS 18.2
- Xcode con soporte para Swift Package Manager
- Acceso a internet para resolver dependencias y conectar con Supabase

## Instalacion y ejecucion

1. Clona este repositorio.
2. Abre `openplace.xcodeproj` en Xcode.
3. Espera a que Swift Package Manager descargue las dependencias.
4. Selecciona un simulador o dispositivo compatible con iOS 18.2 o superior.
5. Ejecuta el proyecto con `Run`.

## Configuracion de backend

La aplicacion utiliza Supabase como backend para:

- autenticacion
- perfiles de usuario
- negocios
- servicios
- horarios
- citas
- almacenamiento de avatar

Actualmente la configuracion del cliente Supabase se encuentra en `openplace/Core/Supabase/SupabaseManager.swift`. Para un entorno mas profesional de distribucion o colaboracion, conviene mover los valores de configuracion a un archivo de entorno o mecanismo de configuracion fuera del codigo fuente.

## Flujo funcional

### Experiencia del cliente

- Explora negocios y categorias desde la pantalla de inicio.
- Busca negocios por texto.
- Consulta informacion detallada del negocio.
- Accede a citas y perfil al iniciar sesion.

### Experiencia del negocio

- Visualiza un panel resumido del negocio.
- Consulta y administra citas.
- Gestiona servicios y horarios.
- Edita informacion del negocio y perfil asociado.

## Autores

- Raul Chavira Narvaez
- Joseph Avila Toledo
