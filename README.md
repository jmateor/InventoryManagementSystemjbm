# Inventory Management System JBM

Este es un sistema automatizado de gestión de inventario desarrollado con ASP.NET Core MVC y la plantilla AdminLTE. El sistema realiza un seguimiento de los equipos y accesorios mediante números INAF (seguimiento de inventario) únicos y gestiona las asignaciones a los usuarios.

## Funcionalidades

1. **Gestión de artículos**
- Seguimiento de equipos con números INAF únicos
- Categorización de artículos (Computadoras, Teléfonos, Redes, Accesorios, etc.)
- Registro de información detallada (marca, modelo, número de serie, fecha de compra, valor)
- Seguimiento del estado de los artículos (Disponible, Asignado, En mantenimiento, Retirado)

2. **Gestión de usuarios**
- Mantener la base de datos de usuarios con información de contacto.
- Registrar la información del departamento y el puesto.

3. **Seguimiento de asignaciones**
- Asignar equipos a los usuarios con fechas de devolución previstas.
- Registrar el historial de asignaciones.
- Devolver los artículos al inventario disponible.

4. **Validación única de INAF**
- Asegurar que cada artículo tenga un número INAF único.
- Evitar asignaciones duplicadas.

5. **AdminLTE Interfaz**
- Interfaz web moderna y adaptable
- Panel de control con estadísticas de inventario
- Navegación y formularios intuitivos

## Technology Stack

- ASP.NET Core MVC
- Entity Framework Core
- SQL Server
- AdminLTE 3.2.0 Template
- Bootstrap 4
- jQuery

## Esquema de la base de datos

El sistema utiliza las siguientes tablas:
1. **Categorías** - Categorías/tipos de equipo
2. **Artículos** - Artículos individuales del inventario con seguimiento INAF
3. **Usuarios** - Personal al que se le puede asignar equipo
4. **Asignaciones** - Seguimiento de la asignación de equipo a los usuarios
5. **Historial de asignaciones** - Registro histórico de las asignaciones de equipo

## Installation

1. Clone the repository
2. Update the connection string in `appsettings.json`
3. Run the SQL script in `Scripts/CreateDatabase.sql` to create the database
4. Build and run the application:

```bash
dotnet build
dotnet run
```

## Uso

1. Acceda a la aplicación en su navegador.
2. Utilice el menú de navegación para gestionar:
- Artículos: Añada, edite y realice el seguimiento de los artículos del inventario.
- Categorías: Organice los artículos por categoría.
- Usuarios: Gestione el personal al que se le puede asignar equipo.
- Asignaciones: Realice el seguimiento de las asignaciones de equipo a los usuarios.

## Funciones de seguridad
- Validación INAF única para evitar duplicados.
- Seguimiento del estado para garantizar que los artículos no se asignen dos veces.
- Validación de entrada en todos los formularios.
- Consultas parametrizadas mediante Entity Framework.
- Tokens antifalsificación en todos los formularios.

## Mejoras futuras
- Informes y análisis avanzados.
- Integración de escaneo de códigos de barras/QR.
- Notificaciones por correo electrónico sobre la expiración de las asignaciones.
- Compatibilidad con múltiples usuarios.
- Mejoras en la adaptabilidad a dispositivos móviles.