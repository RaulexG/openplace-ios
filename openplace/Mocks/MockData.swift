import Foundation

enum MockData {
    static let categories: [Category] = [
        Category(id: "cat-1", name: "Barberia", icon: "scissors"),
        Category(id: "cat-2", name: "Estetica", icon: "sparkles"),
        Category(id: "cat-3", name: "Clinica", icon: "cross.case"),
        Category(id: "cat-4", name: "Spa", icon: "drop")
    ]

    static let businesses: [BusinessModel] = [
        BusinessModel(
            id: "bus-1",
            ownerId: "owner-1",
            categoryId: "cat-1",
            name: "Don Morell",
            categoryName: "Barberia fina",
            city: "Tuxtla Gutierrez",
            address: "16 Nte. Pte. 132, Plaza Marfil",
            description: "Cortes, barba y atencion profesional para citas rapidas y bien organizadas.",
            phone: "961 186 1040",
            imageURL: nil,
            imageName: "Donmorell",
            rating: 4.8,
            isActive: true
        ),
        BusinessModel(
            id: "bus-2",
            ownerId: "owner-2",
            categoryId: "cat-2",
            name: "Aura Studio",
            categoryName: "Estetica",
            city: "Tuxtla Gutierrez",
            address: "Boulevard Belisario 500, Local 8",
            description: "Peinados, color y servicios de belleza con atencion personalizada.",
            phone: "961 000 0001",
            imageURL: nil,
            imageName: "Donmorell",
            rating: 4.7,
            isActive: true
        ),
        BusinessModel(
            id: "bus-3",
            ownerId: "owner-3",
            categoryId: "cat-3",
            name: "Clinica Nova",
            categoryName: "Consulta general",
            city: "Tuxtla Gutierrez",
            address: "Av. Central 240, Consultorio 4",
            description: "Consultas y revisiones con agenda simple para pacientes recurrentes.",
            phone: "961 000 0002",
            imageURL: nil,
            imageName: "Donmorell",
            rating: 4.9,
            isActive: true
        )
    ]

    static let services: [BusinessService] = [
        BusinessService(id: "srv-1", businessId: "bus-1", name: "Corte clasico", durationMinutes: 45, price: 180, isActive: true, createdAt: nil, updatedAt: nil),
        BusinessService(id: "srv-2", businessId: "bus-1", name: "Corte + barba", durationMinutes: 60, price: 260, isActive: true, createdAt: nil, updatedAt: nil),
        BusinessService(id: "srv-3", businessId: "bus-1", name: "Tratamiento premium", durationMinutes: 75, price: 320, isActive: false, createdAt: nil, updatedAt: nil)
    ]

    static let businessHours: [BusinessHour] = [
        BusinessHour(id: "hr-1", businessId: "bus-1", dayOfWeek: 1, openTime: "09:00 AM", closeTime: "07:00 PM", isAvailable: true, createdAt: nil, updatedAt: nil),
        BusinessHour(id: "hr-2", businessId: "bus-1", dayOfWeek: 6, openTime: "10:00 AM", closeTime: "04:00 PM", isAvailable: true, createdAt: nil, updatedAt: nil),
        BusinessHour(id: "hr-3", businessId: "bus-1", dayOfWeek: 0, openTime: "-", closeTime: "-", isAvailable: false, createdAt: nil, updatedAt: nil)
    ]

    static let customerAppointments: [AppointmentModel] = [
        AppointmentModel(id: "app-1", customerId: "profile-1", businessId: "bus-1", serviceId: "srv-1", businessName: "Don Morell", serviceName: "Corte clasico", customerName: nil, appointmentDate: .now, dateText: "12 mayo 2026", timeText: "10:00 AM", status: .confirmed, createdAt: nil, updatedAt: nil),
        AppointmentModel(id: "app-2", customerId: "profile-1", businessId: "bus-3", serviceId: "srv-9", businessName: "Clinica Nova", serviceName: "Consulta general", customerName: nil, appointmentDate: .now, dateText: "15 mayo 2026", timeText: "05:30 PM", status: .pending, createdAt: nil, updatedAt: nil)
    ]

    static let businessAppointments: [AppointmentModel] = [
        AppointmentModel(id: "app-3", customerId: "profile-2", businessId: "bus-1", serviceId: "srv-1", businessName: "Don Morell", serviceName: "Corte clasico", customerName: "Cliente 1", appointmentDate: .now, dateText: "Hoy", timeText: "09:00 AM", status: .pending, createdAt: nil, updatedAt: nil),
        AppointmentModel(id: "app-4", customerId: "profile-3", businessId: "bus-1", serviceId: "srv-2", businessName: "Don Morell", serviceName: "Corte + barba", customerName: "Cliente 2", appointmentDate: .now, dateText: "Hoy", timeText: "12:00 PM", status: .confirmed, createdAt: nil, updatedAt: nil),
        AppointmentModel(id: "app-5", customerId: "profile-4", businessId: "bus-1", serviceId: "srv-1", businessName: "Don Morell", serviceName: "Corte clasico", customerName: "Cliente 3", appointmentDate: .now, dateText: "Manana", timeText: "11:30 AM", status: .cancelled, createdAt: nil, updatedAt: nil)
    ]

    static let availableSlots = ["09:00 AM", "10:30 AM", "12:00 PM", "04:00 PM"]

    static let customerProfile = Profile(
        id: "profile-1",
        fullName: "Raul Chavira",
        email: "raul@openplace.app",
        phone: "9611861040",
        avatarURL: nil,
        role: .customer,
        createdAt: .now,
        updatedAt: nil
    )

    static let ownerProfile = Profile(
        id: "owner-1",
        fullName: "Don Morell",
        email: "negocio@openplace.app",
        phone: "9610000000",
        avatarURL: nil,
        role: .businessOwner,
        createdAt: .now,
        updatedAt: nil
    )
}
