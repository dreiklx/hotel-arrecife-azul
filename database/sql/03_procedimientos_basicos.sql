USE HotelDB;
GO

CREATE OR ALTER PROCEDURE sp_Hotel_Insertar
    @Nombre NVARCHAR(100), @Descripcion NVARCHAR(500), @LogoUrl NVARCHAR(255), @Direccion NVARCHAR(255),
    @Latitud DECIMAL(9,6), @Longitud DECIMAL(9,6), @Telefono VARCHAR(20), @Correo VARCHAR(100),
    @PorcentajeImpuesto DECIMAL(5,2) = 13
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Hotel (Nombre, Descripcion, LogoUrl, Direccion, Latitud, Longitud, Telefono, Correo, PorcentajeImpuesto)
        VALUES (@Nombre, @Descripcion, @LogoUrl, @Direccion, @Latitud, @Longitud, @Telefono, @Correo, @PorcentajeImpuesto);
        COMMIT;
        SELECT SCOPE_IDENTITY() AS HotelId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Hotel_Obtener @HotelId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT * FROM Hotel WHERE @HotelId IS NULL OR HotelId = @HotelId;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Hotel_Actualizar
    @HotelId INT, @Nombre NVARCHAR(100), @Descripcion NVARCHAR(500), @LogoUrl NVARCHAR(255), @Direccion NVARCHAR(255),
    @Latitud DECIMAL(9,6), @Longitud DECIMAL(9,6), @Telefono VARCHAR(20), @Correo VARCHAR(100),
    @PorcentajeImpuesto DECIMAL(5,2)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE Hotel
        SET Nombre = @Nombre, Descripcion = @Descripcion, LogoUrl = @LogoUrl, Direccion = @Direccion,
            Latitud = @Latitud, Longitud = @Longitud, Telefono = @Telefono, Correo = @Correo,
            PorcentajeImpuesto = @PorcentajeImpuesto
        WHERE HotelId = @HotelId;
        IF @@ROWCOUNT = 0 THROW 50000, 'El hotel no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Hotel_Eliminar @HotelId INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DELETE FROM Hotel WHERE HotelId = @HotelId;
        IF @@ROWCOUNT = 0 THROW 50000, 'El hotel no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_ImagenSitio_Insertar
    @HotelId INT, @Tipo VARCHAR(10), @Titulo NVARCHAR(100), @ImagenUrl NVARCHAR(255), @Orden TINYINT = 1, @Activo BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO ImagenSitio (HotelId, Tipo, Titulo, ImagenUrl, Orden, Activo)
        VALUES (@HotelId, @Tipo, @Titulo, @ImagenUrl, @Orden, @Activo);
        COMMIT;
        SELECT SCOPE_IDENTITY() AS ImagenId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_ImagenSitio_Obtener @ImagenId INT = NULL, @Tipo VARCHAR(10) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT * FROM ImagenSitio
        WHERE (@ImagenId IS NULL OR ImagenId = @ImagenId) AND (@Tipo IS NULL OR Tipo = @Tipo)
        ORDER BY Tipo, Orden;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_ImagenSitio_Actualizar
    @ImagenId INT, @Tipo VARCHAR(10), @Titulo NVARCHAR(100), @ImagenUrl NVARCHAR(255), @Orden TINYINT, @Activo BIT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE ImagenSitio
        SET Tipo = @Tipo, Titulo = @Titulo, ImagenUrl = @ImagenUrl, Orden = @Orden, Activo = @Activo
        WHERE ImagenId = @ImagenId;
        IF @@ROWCOUNT = 0 THROW 50000, 'La imagen no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_ImagenSitio_Eliminar @ImagenId INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DELETE FROM ImagenSitio WHERE ImagenId = @ImagenId;
        IF @@ROWCOUNT = 0 THROW 50000, 'La imagen no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_TipoHabitacion_Insertar
    @Nombre NVARCHAR(60), @Descripcion NVARCHAR(500), @Capacidad TINYINT, @PrecioNoche DECIMAL(12,2),
    @FotoUrl NVARCHAR(255) = NULL, @Activo BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO TipoHabitacion (Nombre, Descripcion, Capacidad, PrecioNoche, FotoUrl, Activo)
        VALUES (@Nombre, @Descripcion, @Capacidad, @PrecioNoche, @FotoUrl, @Activo);
        COMMIT;
        SELECT SCOPE_IDENTITY() AS TipoHabitacionId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_TipoHabitacion_Obtener @TipoHabitacionId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT * FROM TipoHabitacion
        WHERE @TipoHabitacionId IS NULL OR TipoHabitacionId = @TipoHabitacionId
        ORDER BY PrecioNoche;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_TipoHabitacion_Actualizar
    @TipoHabitacionId INT, @Nombre NVARCHAR(60), @Descripcion NVARCHAR(500), @Capacidad TINYINT,
    @PrecioNoche DECIMAL(12,2), @FotoUrl NVARCHAR(255), @Activo BIT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE TipoHabitacion
        SET Nombre = @Nombre, Descripcion = @Descripcion, Capacidad = @Capacidad,
            PrecioNoche = @PrecioNoche, FotoUrl = @FotoUrl, Activo = @Activo
        WHERE TipoHabitacionId = @TipoHabitacionId;
        IF @@ROWCOUNT = 0 THROW 50000, 'El tipo de habitación no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_TipoHabitacion_Eliminar @TipoHabitacionId INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DELETE FROM TipoHabitacion WHERE TipoHabitacionId = @TipoHabitacionId;
        IF @@ROWCOUNT = 0 THROW 50000, 'El tipo de habitación no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_Habitacion_Insertar
    @TipoHabitacionId INT, @Numero VARCHAR(10), @Piso TINYINT, @Estado VARCHAR(15) = 'DISPONIBLE'
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Habitacion (TipoHabitacionId, Numero, Piso, Estado)
        VALUES (@TipoHabitacionId, @Numero, @Piso, @Estado);
        COMMIT;
        SELECT SCOPE_IDENTITY() AS HabitacionId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Habitacion_Obtener @HabitacionId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT h.*, t.Nombre AS TipoHabitacion
        FROM Habitacion h
        JOIN TipoHabitacion t ON t.TipoHabitacionId = h.TipoHabitacionId
        WHERE @HabitacionId IS NULL OR h.HabitacionId = @HabitacionId
        ORDER BY h.Numero;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Habitacion_Actualizar
    @HabitacionId INT, @TipoHabitacionId INT, @Numero VARCHAR(10), @Piso TINYINT, @Estado VARCHAR(15)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE Habitacion
        SET TipoHabitacionId = @TipoHabitacionId, Numero = @Numero, Piso = @Piso, Estado = @Estado
        WHERE HabitacionId = @HabitacionId;
        IF @@ROWCOUNT = 0 THROW 50000, 'La habitación no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Habitacion_Eliminar @HabitacionId INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DELETE FROM Habitacion WHERE HabitacionId = @HabitacionId;
        IF @@ROWCOUNT = 0 THROW 50000, 'La habitación no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_Servicio_Insertar @Nombre NVARCHAR(80), @Precio DECIMAL(12,2), @Activo BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Servicio (Nombre, Precio, Activo) VALUES (@Nombre, @Precio, @Activo);
        COMMIT;
        SELECT SCOPE_IDENTITY() AS ServicioId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Servicio_Obtener @ServicioId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT * FROM Servicio WHERE @ServicioId IS NULL OR ServicioId = @ServicioId ORDER BY Nombre;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Servicio_Actualizar @ServicioId INT, @Nombre NVARCHAR(80), @Precio DECIMAL(12,2), @Activo BIT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE Servicio SET Nombre = @Nombre, Precio = @Precio, Activo = @Activo WHERE ServicioId = @ServicioId;
        IF @@ROWCOUNT = 0 THROW 50000, 'El servicio no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Servicio_Eliminar @ServicioId INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DELETE FROM Servicio WHERE ServicioId = @ServicioId;
        IF @@ROWCOUNT = 0 THROW 50000, 'El servicio no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_Usuario_Insertar
    @PersonaId INT, @Rol VARCHAR(20), @ContrasenaHash VARCHAR(255), @Activo BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Usuario (PersonaId, Rol, ContrasenaHash, Activo)
        VALUES (@PersonaId, @Rol, @ContrasenaHash, @Activo);
        COMMIT;
        SELECT SCOPE_IDENTITY() AS UsuarioId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Usuario_Obtener @UsuarioId INT = NULL, @Correo VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT u.UsuarioId, u.PersonaId, p.Nombre, p.Apellidos, p.Correo, u.Rol, u.ContrasenaHash, u.Activo
        FROM Usuario u
        JOIN Persona p ON p.PersonaId = u.PersonaId
        WHERE (@UsuarioId IS NULL OR u.UsuarioId = @UsuarioId)
          AND (@Correo IS NULL OR p.Correo = @Correo);
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Usuario_Actualizar @UsuarioId INT, @Rol VARCHAR(20), @ContrasenaHash VARCHAR(255), @Activo BIT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE Usuario SET Rol = @Rol, ContrasenaHash = @ContrasenaHash, Activo = @Activo WHERE UsuarioId = @UsuarioId;
        IF @@ROWCOUNT = 0 THROW 50000, 'El usuario no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Usuario_Eliminar @UsuarioId INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DELETE FROM Usuario WHERE UsuarioId = @UsuarioId;
        IF @@ROWCOUNT = 0 THROW 50000, 'El usuario no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_Cargo_Insertar @ReservaId INT, @ServicioId INT, @Cantidad INT = 1
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Cargo (ReservaId, ServicioId, Cantidad, PrecioUnitario)
        SELECT @ReservaId, ServicioId, @Cantidad, Precio FROM Servicio WHERE ServicioId = @ServicioId AND Activo = 1;
        IF @@ROWCOUNT = 0 THROW 50000, 'El servicio no existe o no está activo.', 1;
        COMMIT;
        SELECT SCOPE_IDENTITY() AS CargoId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Cargo_Obtener @CargoId INT = NULL, @ReservaId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT c.*, s.Nombre AS Servicio, c.Cantidad * c.PrecioUnitario AS Subtotal
        FROM Cargo c
        JOIN Servicio s ON s.ServicioId = c.ServicioId
        WHERE (@CargoId IS NULL OR c.CargoId = @CargoId) AND (@ReservaId IS NULL OR c.ReservaId = @ReservaId)
        ORDER BY c.Fecha;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Cargo_Actualizar @CargoId INT, @Cantidad INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE Cargo SET Cantidad = @Cantidad WHERE CargoId = @CargoId;
        IF @@ROWCOUNT = 0 THROW 50000, 'El cargo no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE sp_Cargo_Eliminar @CargoId INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DELETE FROM Cargo WHERE CargoId = @CargoId;
        IF @@ROWCOUNT = 0 THROW 50000, 'El cargo no existe.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
