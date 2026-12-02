USE HotelDB;
GO

IF OBJECT_ID(N'dbo.Hotel', N'U') IS NULL
CREATE TABLE Hotel (
    HotelId INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(100) NOT NULL,
    Descripcion NVARCHAR(500) NULL,
    LogoUrl NVARCHAR(255) NULL,
    Direccion NVARCHAR(255) NOT NULL,
    Latitud DECIMAL(9,6) NULL,
    Longitud DECIMAL(9,6) NULL,
    Telefono VARCHAR(20) NOT NULL,
    Correo VARCHAR(100) NOT NULL,
    PorcentajeImpuesto DECIMAL(5,2) NOT NULL DEFAULT 13
        CHECK (PorcentajeImpuesto BETWEEN 0 AND 100)
);
GO

IF OBJECT_ID(N'dbo.ImagenSitio', N'U') IS NULL
CREATE TABLE ImagenSitio (
    ImagenId INT IDENTITY(1,1) PRIMARY KEY,
    HotelId INT NOT NULL REFERENCES Hotel(HotelId),
    Tipo VARCHAR(10) NOT NULL CHECK (Tipo IN ('SLIDE', 'GALERIA')),
    Titulo NVARCHAR(100) NULL,
    ImagenUrl NVARCHAR(255) NOT NULL,
    Orden TINYINT NOT NULL DEFAULT 1,
    Activo BIT NOT NULL DEFAULT 1
);
GO

IF OBJECT_ID(N'dbo.Persona', N'U') IS NULL
CREATE TABLE Persona (
    PersonaId INT IDENTITY(1,1) PRIMARY KEY,
    Cedula VARBINARY(256) NOT NULL,
    Nombre NVARCHAR(60) NOT NULL,
    Apellidos NVARCHAR(100) NOT NULL,
    Correo VARCHAR(100) NOT NULL UNIQUE,
    Telefono VARBINARY(256) NULL,
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);
GO

IF OBJECT_ID(N'dbo.Huesped', N'U') IS NULL
CREATE TABLE Huesped (
    PersonaId INT PRIMARY KEY REFERENCES Persona(PersonaId),
    Nacionalidad NVARCHAR(30) NOT NULL DEFAULT 'Costa Rica'
);
GO

IF OBJECT_ID(N'dbo.Empleado', N'U') IS NULL
CREATE TABLE Empleado (
    PersonaId INT PRIMARY KEY REFERENCES Persona(PersonaId),
    Puesto VARCHAR(20) NOT NULL CHECK (Puesto IN ('ADMINISTRADOR', 'RECEPCIONISTA')),
    Salario DECIMAL(12,2) NOT NULL CHECK (Salario > 0)
);
GO

IF OBJECT_ID(N'dbo.Usuario', N'U') IS NULL
CREATE TABLE Usuario (
    UsuarioId INT IDENTITY(1,1) PRIMARY KEY,
    PersonaId INT NOT NULL UNIQUE REFERENCES Persona(PersonaId),
    Rol VARCHAR(20) NOT NULL CHECK (Rol IN ('ADMINISTRADOR', 'RECEPCIONISTA', 'HUESPED')),
    ContrasenaHash VARCHAR(255) NOT NULL,
    Activo BIT NOT NULL DEFAULT 1
);
GO

IF OBJECT_ID(N'dbo.TipoHabitacion', N'U') IS NULL
CREATE TABLE TipoHabitacion (
    TipoHabitacionId INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(60) NOT NULL UNIQUE,
    Descripcion NVARCHAR(500) NULL,
    Capacidad TINYINT NOT NULL CHECK (Capacidad > 0),
    PrecioNoche DECIMAL(12,2) NOT NULL CHECK (PrecioNoche > 0),
    FotoUrl NVARCHAR(255) NULL,
    Activo BIT NOT NULL DEFAULT 1
);
GO

IF OBJECT_ID(N'dbo.Habitacion', N'U') IS NULL
CREATE TABLE Habitacion (
    HabitacionId INT IDENTITY(1,1) PRIMARY KEY,
    TipoHabitacionId INT NOT NULL REFERENCES TipoHabitacion(TipoHabitacionId),
    Numero VARCHAR(10) NOT NULL UNIQUE,
    Piso TINYINT NOT NULL,
    Estado VARCHAR(15) NOT NULL DEFAULT 'DISPONIBLE'
        CHECK (Estado IN ('DISPONIBLE', 'OCUPADA', 'SUCIA', 'MANTENIMIENTO'))
);
GO

IF OBJECT_ID(N'dbo.Reserva', N'U') IS NULL
CREATE TABLE Reserva (
    ReservaId INT IDENTITY(1,1) PRIMARY KEY,
    PersonaId INT NOT NULL REFERENCES Huesped(PersonaId),
    FechaEntrada DATE NOT NULL,
    FechaSalida DATE NOT NULL,
    CantPersonas TINYINT NOT NULL CHECK (CantPersonas > 0),
    Estado VARCHAR(12) NOT NULL DEFAULT 'PENDIENTE'
        CHECK (Estado IN ('PENDIENTE', 'CONFIRMADA', 'EN_CURSO', 'FINALIZADA', 'CANCELADA')),
    Total DECIMAL(12,2) NOT NULL DEFAULT 0,
    FechaReserva DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT CK_Reserva_Fechas CHECK (FechaSalida > FechaEntrada)
);
GO

IF OBJECT_ID(N'dbo.DetalleReserva', N'U') IS NULL
CREATE TABLE DetalleReserva (
    ReservaId INT NOT NULL REFERENCES Reserva(ReservaId),
    HabitacionId INT NOT NULL REFERENCES Habitacion(HabitacionId),
    Noches TINYINT NOT NULL CHECK (Noches > 0),
    PrecioNoche DECIMAL(12,2) NOT NULL,
    Subtotal DECIMAL(12,2) NOT NULL,
    PRIMARY KEY (ReservaId, HabitacionId)
);
GO

IF OBJECT_ID(N'dbo.Servicio', N'U') IS NULL
CREATE TABLE Servicio (
    ServicioId INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(80) NOT NULL UNIQUE,
    Precio DECIMAL(12,2) NOT NULL CHECK (Precio > 0),
    Activo BIT NOT NULL DEFAULT 1
);
GO

IF OBJECT_ID(N'dbo.Cargo', N'U') IS NULL
CREATE TABLE Cargo (
    CargoId INT IDENTITY(1,1) PRIMARY KEY,
    ReservaId INT NOT NULL REFERENCES Reserva(ReservaId),
    ServicioId INT NOT NULL REFERENCES Servicio(ServicioId),
    Cantidad INT NOT NULL CHECK (Cantidad > 0),
    PrecioUnitario DECIMAL(12,2) NOT NULL,
    Fecha DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);
GO

IF OBJECT_ID(N'dbo.Pago', N'U') IS NULL
CREATE TABLE Pago (
    PagoId INT IDENTITY(1,1) PRIMARY KEY,
    ReservaId INT NOT NULL REFERENCES Reserva(ReservaId),
    Tipo VARCHAR(10) NOT NULL CHECK (Tipo IN ('ADELANTO', 'PAGO', 'REEMBOLSO')),
    Metodo VARCHAR(15) NOT NULL CHECK (Metodo IN ('EFECTIVO', 'TARJETA', 'SINPE')),
    Monto DECIMAL(12,2) NOT NULL CHECK (Monto > 0),
    Fecha DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);
GO

IF OBJECT_ID(N'dbo.Auditoria', N'U') IS NULL
CREATE TABLE Auditoria (
    AuditoriaId INT IDENTITY(1,1) PRIMARY KEY,
    Tabla VARCHAR(30) NOT NULL,
    Operacion CHAR(1) NOT NULL CHECK (Operacion IN ('I', 'U', 'D')),
    Datos NVARCHAR(MAX) NULL,
    Usuario NVARCHAR(128) NOT NULL DEFAULT SUSER_SNAME(),
    Fecha DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Reserva_Fechas' AND object_id = OBJECT_ID('dbo.Reserva'))
    CREATE INDEX IX_Reserva_Fechas ON Reserva (Estado, FechaEntrada, FechaSalida);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Reserva_Persona' AND object_id = OBJECT_ID('dbo.Reserva'))
    CREATE INDEX IX_Reserva_Persona ON Reserva (PersonaId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Detalle_Habitacion' AND object_id = OBJECT_ID('dbo.DetalleReserva'))
    CREATE INDEX IX_Detalle_Habitacion ON DetalleReserva (HabitacionId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Habitacion_Tipo' AND object_id = OBJECT_ID('dbo.Habitacion'))
    CREATE INDEX IX_Habitacion_Tipo ON Habitacion (TipoHabitacionId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Cargo_Reserva' AND object_id = OBJECT_ID('dbo.Cargo'))
    CREATE INDEX IX_Cargo_Reserva ON Cargo (ReservaId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Pago_Reserva' AND object_id = OBJECT_ID('dbo.Pago'))
    CREATE INDEX IX_Pago_Reserva ON Pago (ReservaId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Auditoria_Fecha' AND object_id = OBJECT_ID('dbo.Auditoria'))
    CREATE INDEX IX_Auditoria_Fecha ON Auditoria (Fecha, Tabla);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Imagen_Activo_Orden' AND object_id = OBJECT_ID('dbo.ImagenSitio'))
    CREATE INDEX IX_Imagen_Activo_Orden ON ImagenSitio (Activo, Orden) INCLUDE (Tipo);
GO
