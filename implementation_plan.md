# Sistema Completo de Gestión de Almacén de TI

## Contexto y Problemas Detectados

Después de revisar todo el código existente, se identificaron los siguientes **problemas críticos**:

> [!CAUTION]
> ### Bugs Críticos en el Código Actual
> 1. **Enum mismatch**: `ItemStatus.Available` se usa en `InventoryService.cs:218` pero el enum define `Disponible` — esto causa crash en runtime
> 2. **Enum mismatch**: `AssignmentType.Assignment` en `InventoryService.cs:238` pero el enum define `Asignación`
> 3. **Enum mismatch**: `AssignmentType.Return` en `InventoryService.cs:282` pero el enum define `Devolución`
> 4. **INAF obligatorio**: El campo INAF es `[Required]` en todos los items, pero consumibles (mouse/teclado/USB) NO llevan INAF
> 5. **Sin autenticación**: No hay login — cualquiera puede acceder al sistema
> 6. **Sin departamentos**: No existe entidad Departamento — solo es un string en User
> 7. **Sin historial real**: No hay tracking de movimientos ni usuarios anteriores de un equipo
> 8. **Asignación solo a usuarios**: No se puede asignar equipo a un departamento (ej: impresoras)
> 9. **Dashboard estático**: Los contadores están hardcodeados en 0
> 10. **QueryFilter global**: `HasQueryFilter(a => a.IsActive)` oculta asignaciones inactivas, rompiendo el historial

---

## Arquitectura Propuesta — 8 Módulos

```mermaid
graph TB
    subgraph "🔐 Autenticación"
        LOGIN[Login IT Department]
    end
    
    subgraph "📦 Catálogo"
        CAT[Categorías]
        ITEM[Items Base]
    end
    
    subgraph "🏷️ Activos INAF"
        INAF[Equipos con INAF]
        INAF_ASSIGN[Asignación de INAF]
    end
    
    subgraph "👥 Personas"
        COLAB[Colaboradores]
        DEPT[Departamentos]
    end
    
    subgraph "🔄 Asignaciones"
        ASSIGN_USER[A Colaborador]
        ASSIGN_DEPT[A Departamento]
    end
    
    subgraph "📋 Movimientos"
        MOV[Historial Completo]
        TRACK[Tracking por Equipo]
    end
    
    subgraph "🏢 Almacén"
        WH_AVAILABLE[Disponible]
        WH_DISCHARGE[Para Descargo]
        WH_REPAIR[En Reparación]
        WH_DISCARD[Descartado]
    end
    
    subgraph "🖱️ Consumibles"
        CONS[Sin INAF]
        CONS_ASSIGN[Asignación Simple]
    end
    
    subgraph "📊 Reportes"
        RPT_MOV[Reporte Movimientos]
        RPT_SEARCH[Búsqueda Global]
        RPT_PDF[Generación PDF]
        RPT_HIST[Historial Equipo]
    end
    
    LOGIN --> CAT
    LOGIN --> INAF
    LOGIN --> COLAB
    LOGIN --> ASSIGN_USER
    LOGIN --> MOV
    LOGIN --> WH_AVAILABLE
    LOGIN --> CONS
    LOGIN --> RPT_MOV
```

---

## User Review Required

> [!IMPORTANT]
> ### Decisiones de Diseño que Requieren Aprobación
> 
> 1. **Base de datos**: Se recreará la BD con el nuevo esquema. ¿Hay datos existentes que necesiten migrarse?
> 2. **Usuarios del sistema**: ¿El login será solo para personal de TI? ¿Cuántos usuarios del sistema necesitas?
> 3. **El nombre "User" se renombrará a "Colaborador"** para no confundir con usuario del sistema (AdminUser)
> 4. **INAF manual vs automático**: ¿El código INAF se escribe manualmente al asignar el equipo, o se genera automáticamente?
> 5. **Impresoras**: Mencionas que van a departamentos. ¿Pueden también ir a un colaborador específico, o siempre al departamento?

---

## Proposed Changes

### Modelo de Datos Completo

```mermaid
erDiagram
    AdminUser {
        int Id PK
        string Username
        string PasswordHash
        string FullName
        string Email
        bool IsActive
        datetime CreatedAt
    }
    
    Department {
        int Id PK
        string Name
        string Code
        string Location
        datetime CreatedAt
    }
    
    Collaborator {
        int Id PK
        string FirstName
        string LastName
        string EmployeeId UK
        int DepartmentId FK
        string Position
        string Phone
        string Email
        bool IsActive
        datetime CreatedAt
    }
    
    Category {
        int Id PK
        string Name
        string Description
        int ItemType "Equipment/Consumable/Fleet"
        bool RequiresINAF
        datetime CreatedAt
    }
    
    Item {
        int Id PK
        string INAF "nullable - solo para equipos INAF"
        int CategoryId FK
        string Brand
        string Model
        string SerialNumber
        string ServiceTag
        string Description
        int Status "enum"
        int ItemType "Equipment/Consumable/Fleet"
        datetime AcquisitionDate
        datetime CreatedAt
        datetime UpdatedAt
    }
    
    Assignment {
        int Id PK
        int ItemId FK
        int CollaboratorId FK "nullable"
        int DepartmentId FK "nullable"
        string INAF "INAF asignado en este momento"
        datetime AssignedDate
        datetime ReturnDate "nullable"
        string Notes
        bool IsActive
        string AssignedBy
    }
    
    MovementLog {
        int Id PK
        int ItemId FK
        int CollaboratorId FK "nullable"
        int DepartmentId FK "nullable"
        string MovementType "Asignación/Devolución/CambioEstado/AsignaciónINAF"
        string PreviousStatus
        string NewStatus
        string PreviousINAF
        string NewINAF
        string Notes
        string PerformedBy
        datetime Date
    }
    
    Department ||--o{ Collaborator : "tiene"
    Category ||--o{ Item : "clasifica"
    Item ||--o{ Assignment : "asignado en"
    Collaborator ||--o{ Assignment : "recibe"
    Department ||--o{ Assignment : "recibe"
    Item ||--o{ MovementLog : "registra"
    Collaborator ||--o{ MovementLog : "involucrado"
    Department ||--o{ MovementLog : "involucrado"
```

---

### Componente 1: Modelos

#### [MODIFY] [Item.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Models/Item.cs)
- Renombrar `ItemStatus` enum con valores correctos y completos
- Agregar `ItemType` enum: `EquipoConINAF`, `Consumible`, `Flota`
- Hacer `INAF` nullable (no requerido para consumibles/flotas)
- Eliminar campos redundantes (`Name`, `PurchaseDate`, `PurchasePrice`, `WarrantyExpiry`, `Location`, `Notes`)
- Agregar lógica de negocio para validar INAF según tipo

```csharp
public enum ItemStatus
{
    Disponible,        // En almacén, listo para usar
    Asignado,          // Asignado a colaborador o departamento
    EnReparacion,      // Dañado, en proceso de reparación
    ParaDescargo,      // Pendiente de descargo institucional
    Descartado,        // Desechado/tirado
    DanadoParaDescargo // Dañado y pendiente de descargo
}

public enum ItemType
{
    EquipoConINAF,  // Computadoras, monitores, CPU, impresoras
    Consumible,      // Mouse, teclado, USB, adaptadores red
    Flota            // Celulares, equipos sin INAF asignados a usuario
}
```

#### [NEW] [Department.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Models/Department.cs)
- Entidad completa de Departamento con código, nombre, ubicación
- Navegación a Colaboradores y Asignaciones

#### [MODIFY] [User.cs → Collaborator.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Models/Collaborator.cs)
- Renombrar de `User` a `Collaborator` para evitar confusión con usuario del sistema
- FK real a `Department` en vez de string
- Agregar `IsActive` como propiedad persistida

#### [NEW] [AdminUser.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Models/AdminUser.cs)
- Usuario del sistema para login (departamento de TI)
- Username, PasswordHash (BCrypt), FullName, Email

#### [MODIFY] [Assignment.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Models/Assignment.cs)
- `CollaboratorId` nullable + `DepartmentId` nullable (uno u otro)
- Campo `INAF` para registrar el INAF asignado al momento
- Eliminar `Type` enum (redundante — se infiere de `IsActive` + `ReturnDate`)
- Eliminar `ExpectedReturnDate` (no aplica en este flujo)

#### [NEW] [MovementLog.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Models/MovementLog.cs)
- Registro inmutable de CADA movimiento del sistema
- Tipos: Asignación, Devolución, CambioEstado, AsignaciónINAF, Descargo
- Referencia a item, colaborador/departamento, usuario que ejecutó

#### [DELETE] [AssignmentHistory.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Models/AssignmentHistory.cs)
- Reemplazada completamente por `MovementLog`

---

### Componente 2: Data / DbContext

#### [MODIFY] [ApplicationDbContext.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Data/ApplicationDbContext.cs)
- Agregar `DbSet<Department>`, `DbSet<Collaborator>`, `DbSet<AdminUser>`, `DbSet<MovementLog>`
- Renombrar `Users` → `Collaborators`
- Eliminar `AssignmentHistories`
- **Eliminar QueryFilter** de Assignment (rompe búsqueda de historial)
- Agregar índice único en `INAF` solo cuando no es null
- Agregar índice en `SerialNumber`, `ServiceTag`
- Configurar relaciones Collaborator↔Department, Assignment↔Department
- Seed de datos iniciales: admin user, categorías, departamentos

---

### Componente 3: Servicios

#### [MODIFY] [IInventoryService.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Services/IInventoryService.cs)
Reestructurar en interfaces más granulares:

#### [NEW] [IAuthService.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Services/IAuthService.cs)
```csharp
Task<AdminUser?> AuthenticateAsync(string username, string password);
Task<AdminUser?> GetCurrentUserAsync();
```

#### [NEW] [IDepartmentService.cs + DepartmentService.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Services/IDepartmentService.cs)
- CRUD de departamentos

#### [NEW] [ICollaboratorService.cs + CollaboratorService.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Services/ICollaboratorService.cs)
- CRUD de colaboradores con incluye Department

#### [NEW] [IAssignmentService.cs + AssignmentService.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Services/IAssignmentService.cs)
- `AssignToCollaborator(itemId, collaboratorId, inaf?, notes)`
- `AssignToDepartment(itemId, departmentId, inaf?, notes)` 
- `ReturnItem(assignmentId, returnStatus, notes)`
- `GetItemHistory(itemId)` — todos los usuarios/departamentos anteriores
- Auto-crea `MovementLog` en cada operación

#### [NEW] [IMovementService.cs + MovementService.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Services/IMovementService.cs)
- `GetAllMovements(filters)` — con filtros por fecha, tipo, item, usuario
- `GetMovementsByItem(itemId)`
- `GetMovementsByCollaborator(collaboratorId)`
- `GetMovementsByDepartment(departmentId)`

#### [NEW] [ISearchService.cs + SearchService.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Services/ISearchService.cs)
- Búsqueda global por: INAF, marca, serial, service tag, departamento, usuario
- Retorna items con su asignación actual e historial

#### [MODIFY] [InventoryService.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Services/InventoryService.cs)
- Simplificar a solo CRUD de Items y Categories
- Corregir los bugs de enum mismatch
- Agregar lógica de validación INAF según ItemType

#### [MODIFY] [PdfService.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Services/PdfService.cs)
- Actualizar para usar Collaborator en vez de User
- Agregar reporte de historial de equipo
- Agregar reporte de inventario por departamento
- Agregar reporte de movimientos

---

### Componente 4: Controladores

#### [NEW] [AuthController.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Controllers/AuthController.cs)
- `GET/POST Login`, `POST Logout`
- Usa cookie authentication

#### [NEW] [DepartmentsController.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Controllers/DepartmentsController.cs)
- CRUD completo de departamentos

#### [MODIFY] [UsersController.cs → CollaboratorsController.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Controllers/CollaboratorsController.cs)
- Renombrar y actualizar para usar Collaborator + Department FK

#### [MODIFY] [AssignmentsController.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Controllers/AssignmentsController.cs)
- Asignar a colaborador O departamento
- Incluir campo INAF en la asignación
- Vista de historial por equipo

#### [NEW] [MovementsController.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Controllers/MovementsController.cs)
- Listado de movimientos con filtros
- Timeline de equipo

#### [NEW] [SearchController.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Controllers/SearchController.cs)
- Endpoint de búsqueda global
- API JSON para búsqueda en tiempo real

#### [NEW] [ReportsController.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Controllers/ReportsController.cs)
- Generación de reportes y PDF
- Dashboard con estadísticas reales

#### [MODIFY] [HomeController.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Controllers/HomeController.cs)
- Dashboard con estadísticas dinámicas reales
- Actividad reciente desde MovementLog
- Gráficos de distribución de equipos

#### [DELETE] [ItemStatusController.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Controllers/ItemStatusController.cs)
- Funcionalidad integrada en ItemsController

---

### Componente 5: Vistas

#### [MODIFY] [_Layout.cshtml](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Views/Shared/_Layout.cshtml)
- Sidebar actualizado con los 8 módulos en español
- Iconos descriptivos por módulo
- Mostrar usuario logueado
- Botón de cerrar sesión

#### [NEW] Views/Auth/Login.cshtml
- Pantalla de login profesional con diseño moderno

#### [NEW] Views/Departments/ (Index, Create, Edit, Delete)
- CRUD de departamentos

#### [MODIFY] Views/Users/ → Views/Collaborators/ (Index, Create, Edit, Details)
- Renombrar y agregar selector de departamento
- Vista de detalle muestra equipos asignados

#### [MODIFY] Views/Items/ (Index, Create, Edit, Details)
- Selector de ItemType que cambia la UI
- INAF condicional (solo si el tipo lo requiere)
- Filtros en la lista

#### [MODIFY] Views/Assignments/ (Index, Assign, Return)
- Formulario de asignación con opción colaborador/departamento
- Campo INAF cuando aplica
- Vista de devolución con selección de estado destino

#### [NEW] Views/Movements/Index.cshtml
- Timeline de movimientos con filtros
- Exportar a PDF

#### [NEW] Views/Search/Index.cshtml
- Barra de búsqueda global
- Resultados con tarjetas expandibles
- Historial de usuarios por equipo

#### [NEW] Views/Reports/Index.cshtml
- Dashboard de reportes
- Generación de PDF

#### [MODIFY] Views/Home/Index.cshtml
- Dashboard dinámico con contadores reales
- Gráficos con Chart.js
- Actividad reciente
- Accesos rápidos

---

### Componente 6: Program.cs y Configuración

#### [MODIFY] [Program.cs](file:///e:/para%20crear%20sistema%20de%20inventario/InventoryManagementSystem/Program.cs)
- Agregar Cookie Authentication
- Registrar nuevos servicios (Auth, Department, Collaborator, Assignment, Movement, Search)
- Agregar middleware de autenticación
- Redirigir a login si no autenticado

---

## Reglas de Negocio Clave

| Regla | Descripción |
|-------|-------------|
| **INAF único** | Solo aplica a `EquipoConINAF`. Se asigna al momento de entregar al colaborador/departamento |
| **INAF en asignación** | Se registra en la tabla de asignación Y en el item. Al reasignar, el INAF puede cambiar |
| **Consumibles sin INAF** | Mouse, teclado, USB, adaptadores — se asignan a usuario pero sin código INAF |
| **Flotas sin INAF** | Celulares — se asignan a usuario sin INAF |
| **Impresoras a depto** | Se asignan al departamento, no al colaborador individual |
| **Un item → un dueño** | Cada equipo solo puede estar asignado a UN usuario o UN departamento a la vez |
| **Un usuario → N items** | Un colaborador puede tener múltiples equipos asignados |
| **Devolución al almacén** | Al devolver: Disponible, Para Descargo, Dañado para Reparación, Dañado para Descargo |
| **Consumible dañado** | Si está dañado, puede ser descartado directamente (no vuelve al almacén necesariamente) |
| **Historial completo** | Cada movimiento queda registrado en MovementLog — inmutable |
| **Búsqueda de equipo** | Por INAF, marca, serial, service tag, departamento, usuario |
| **Historial de usuarios** | Para cada equipo se puede ver todos los usuarios anteriores |

---

## Open Questions

> [!IMPORTANT]
> 1. **¿Hay datos existentes en la base de datos que necesiten preservarse?** El nuevo esquema es incompatible — se debe recrear la BD.
> 2. **¿El INAF se ingresa manualmente o se genera con algún formato específico?** Ejemplo: "INAF-2026-001"
> 3. **¿Cuáles son las categorías iniciales que necesitas?** Mis sugerencias:
>    - EquipoConINAF: Computadora, Monitor, CPU, Impresora, Laptop
>    - Consumible: Mouse, Teclado, Memoria USB, Adaptador de Red, Cable
>    - Flota: Celular, Tablet
> 4. **¿Cuántos usuarios administrativos del sistema necesitas?** ¿Solo un admin o varios usuarios de TI?
> 5. **¿La impresora puede ser asignada tanto a un departamento como a un colaborador, o siempre al departamento?**

---

## Verification Plan

### Automated Tests
- Compilar el proyecto: `dotnet build`
- Ejecutar la aplicación: `dotnet run`
- Verificar que la BD se crea correctamente con `EnsureCreated`

### Manual Verification (Browser)
1. Login con credenciales de admin
2. Crear departamentos y colaboradores
3. Crear items de cada tipo (EquipoConINAF, Consumible, Flota)
4. Asignar equipo con INAF a un colaborador
5. Asignar impresora a un departamento
6. Asignar consumible sin INAF a un usuario
7. Devolver equipo con diferentes estados
8. Buscar equipo por INAF, serial, usuario
9. Ver historial de usuarios de un equipo
10. Generar reportes PDF
11. Verificar dashboard con datos reales
