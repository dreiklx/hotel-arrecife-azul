USE HotelDB;
GO

CREATE OR ALTER PROCEDURE sp_CrearReserva
    @PersonaId INT,
    @TipoHabitacionId INT,
    @FechaEntrada DATE,
    @FechaSalida DATE,
    @CantPersonas TINYINT,
    @Adelanto DECIMAL(12,2) = 0,
    @Metodo VARCHAR(15) = NULL,
    @EsperaDemo BIT = 0,
    @CantHabitaciones TINYINT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Noches INT, @Precio DECIMAL(12,2), @Capacidad TINYINT, @Impuesto DECIMAL(5,2),
            @Subtotal DECIMAL(12,2), @Total DECIMAL(12,2), @ReservaId INT, @Bloqueadas INT,
            @Elegidas INT, @Habitaciones NVARCHAR(200);
    DECLARE @Libres TABLE (HabitacionId INT PRIMARY KEY);
    BEGIN TRY
        IF @FechaEntrada < CAST(GETDATE() AS DATE)
            THROW 50001, 'La fecha de entrada no puede ser anterior a hoy.', 1;
        IF @FechaSalida <= @FechaEntrada
            THROW 50001, 'La fecha de salida debe ser posterior a la de entrada.', 1;
        IF @CantHabitaciones < 1
            THROW 50001, 'Debe reservar al menos una habitación.', 1;
        IF NOT EXISTS (SELECT 1 FROM Huesped WHERE PersonaId = @PersonaId)
            THROW 50013, 'El huésped no existe.', 1;

        SELECT @Precio = PrecioNoche, @Capacidad = Capacidad
        FROM TipoHabitacion WHERE TipoHabitacionId = @TipoHabitacionId AND Activo = 1;
        IF @Precio IS NULL
            THROW 50002, 'El tipo de habitación no existe.', 1;
        IF @CantPersonas > @Capacidad * @CantHabitaciones
            THROW 50003, 'La cantidad de personas supera la capacidad de las habitaciones.', 1;
        IF @Adelanto > 0 AND @Metodo IS NULL
            THROW 50004, 'Indique el método de pago del adelanto.', 1;

        BEGIN TRANSACTION;

        SELECT @Bloqueadas = COUNT(*) FROM Habitacion WITH (UPDLOCK, HOLDLOCK)
        WHERE TipoHabitacionId = @TipoHabitacionId;

        IF @EsperaDemo = 1 WAITFOR DELAY '00:00:10';

        INSERT INTO @Libres (HabitacionId)
        SELECT TOP (@CantHabitaciones) h.HabitacionId
        FROM Habitacion h
        WHERE h.TipoHabitacionId = @TipoHabitacionId
          AND h.Estado <> 'MANTENIMIENTO'
          AND NOT EXISTS (SELECT 1
                          FROM DetalleReserva d
                          JOIN Reserva r ON r.ReservaId = d.ReservaId
                          WHERE d.HabitacionId = h.HabitacionId
                            AND r.Estado IN ('PENDIENTE', 'CONFIRMADA', 'EN_CURSO')
                            AND r.FechaEntrada < @FechaSalida
                            AND r.FechaSalida > @FechaEntrada)
        ORDER BY h.Numero;
        SET @Elegidas = @@ROWCOUNT;

        IF @Elegidas < @CantHabitaciones
            THROW 50005, 'No hay habitaciones disponibles de ese tipo para esas fechas.', 1;

        SELECT TOP 1 @Impuesto = PorcentajeImpuesto FROM Hotel;
        SET @Noches = DATEDIFF(DAY, @FechaEntrada, @FechaSalida);
        SET @Subtotal = @Noches * @Precio * @Elegidas;
        SET @Total = ROUND(@Subtotal * (1 + @Impuesto / 100), 2);

        IF @Adelanto > @Total
            THROW 50004, 'El adelanto no puede ser mayor que el total.', 1;

        INSERT INTO Reserva (PersonaId, FechaEntrada, FechaSalida, CantPersonas, Estado, Total)
        VALUES (@PersonaId, @FechaEntrada, @FechaSalida, @CantPersonas,
                CASE WHEN @Adelanto > 0 THEN 'CONFIRMADA' ELSE 'PENDIENTE' END, @Total);
        SET @ReservaId = SCOPE_IDENTITY();

        INSERT INTO DetalleReserva (ReservaId, HabitacionId, Noches, PrecioNoche, Subtotal)
        SELECT @ReservaId, HabitacionId, @Noches, @Precio, @Noches * @Precio FROM @Libres;

        IF @Adelanto > 0
            INSERT INTO Pago (ReservaId, Tipo, Metodo, Monto) VALUES (@ReservaId, 'ADELANTO', @Metodo, @Adelanto);

        SELECT @Habitaciones = STRING_AGG(h.Numero, ', ')
        FROM Habitacion h JOIN @Libres l ON l.HabitacionId = h.HabitacionId;

        COMMIT;

        SELECT @ReservaId AS ReservaId, @Habitaciones AS Habitacion, @Noches AS Noches, @Total AS Total;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_CheckOut
    @ReservaId INT,
    @Monto DECIMAL(12,2) = 0,
    @Metodo VARCHAR(15) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Estado VARCHAR(12), @Hospedaje DECIMAL(12,2), @Consumos DECIMAL(12,2),
            @Impuesto DECIMAL(5,2), @Total DECIMAL(12,2), @Pagado DECIMAL(12,2), @Mensaje NVARCHAR(200);
    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @Estado = Estado FROM Reserva WITH (UPDLOCK) WHERE ReservaId = @ReservaId;
        IF @Estado IS NULL
            THROW 50006, 'La reserva no existe.', 1;
        IF @Estado <> 'EN_CURSO'
            THROW 50007, 'Solo se puede hacer check-out de una reserva EN_CURSO.', 1;

        SELECT @Hospedaje = ISNULL(SUM(Subtotal), 0) FROM DetalleReserva WHERE ReservaId = @ReservaId;
        SELECT @Consumos = ISNULL(SUM(Cantidad * PrecioUnitario), 0) FROM Cargo WHERE ReservaId = @ReservaId;
        SELECT TOP 1 @Impuesto = PorcentajeImpuesto FROM Hotel;
        SET @Total = ROUND((@Hospedaje + @Consumos) * (1 + @Impuesto / 100), 2);

        IF @Monto > 0
        BEGIN
            IF @Metodo IS NULL THROW 50004, 'Indique el método de pago.', 1;
            INSERT INTO Pago (ReservaId, Tipo, Metodo, Monto) VALUES (@ReservaId, 'PAGO', @Metodo, @Monto);
        END

        SELECT @Pagado = ISNULL(SUM(CASE WHEN Tipo = 'REEMBOLSO' THEN -Monto ELSE Monto END), 0)
        FROM Pago WHERE ReservaId = @ReservaId;

        IF @Pagado < @Total
        BEGIN
            SET @Mensaje = CONCAT('Saldo pendiente: ', @Total - @Pagado);
            THROW 50008, @Mensaje, 1;
        END

        UPDATE Reserva SET Estado = 'FINALIZADA', Total = @Total WHERE ReservaId = @ReservaId;

        UPDATE h SET Estado = 'SUCIA'
        FROM Habitacion h
        JOIN DetalleReserva d ON d.HabitacionId = h.HabitacionId
        WHERE d.ReservaId = @ReservaId;

        COMMIT;

        SELECT @ReservaId AS ReservaId, @Hospedaje AS Hospedaje, @Consumos AS Consumos,
               @Total AS Total, @Pagado AS Pagado, @Pagado - @Total AS Vuelto;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_CancelarReserva
    @ReservaId INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Estado VARCHAR(12), @Entrada DATE, @Dias INT, @Pagado DECIMAL(12,2),
            @Reembolso DECIMAL(12,2), @Metodo VARCHAR(15);
    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @Estado = Estado, @Entrada = FechaEntrada
        FROM Reserva WITH (UPDLOCK) WHERE ReservaId = @ReservaId;

        IF @Estado IS NULL
            THROW 50006, 'La reserva no existe.', 1;
        IF @Estado NOT IN ('PENDIENTE', 'CONFIRMADA')
            THROW 50007, 'Solo se pueden cancelar reservas PENDIENTES o CONFIRMADAS.', 1;

        SET @Dias = DATEDIFF(DAY, CAST(GETDATE() AS DATE), @Entrada);

        SELECT @Pagado = ISNULL(SUM(CASE WHEN Tipo = 'REEMBOLSO' THEN -Monto ELSE Monto END), 0)
        FROM Pago WHERE ReservaId = @ReservaId;

        IF @Dias < 3
            SET @Reembolso = ROUND(@Pagado * 0.5, 2);
        ELSE
            SET @Reembolso = @Pagado;

        IF @Reembolso > 0
        BEGIN
            SELECT TOP 1 @Metodo = Metodo FROM Pago WHERE ReservaId = @ReservaId ORDER BY Fecha;
            INSERT INTO Pago (ReservaId, Tipo, Metodo, Monto) VALUES (@ReservaId, 'REEMBOLSO', @Metodo, @Reembolso);
        END

        UPDATE Reserva SET Estado = 'CANCELADA' WHERE ReservaId = @ReservaId;

        COMMIT;

        SELECT @ReservaId AS ReservaId, @Dias AS DiasAnticipacion, @Pagado AS Pagado,
               @Reembolso AS Reembolso, @Pagado - @Reembolso AS Retenido;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_CheckIn @ReservaId INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Estado VARCHAR(12), @Entrada DATE;
    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @Estado = Estado, @Entrada = FechaEntrada FROM Reserva WITH (UPDLOCK) WHERE ReservaId = @ReservaId;
        IF @Estado IS NULL
            THROW 50006, 'La reserva no existe.', 1;
        IF @Estado NOT IN ('PENDIENTE', 'CONFIRMADA')
            THROW 50007, 'La reserva no está pendiente ni confirmada.', 1;
        IF @Entrada > CAST(GETDATE() AS DATE)
            THROW 50001, 'Todavía no es la fecha de entrada.', 1;

        UPDATE Reserva SET Estado = 'EN_CURSO' WHERE ReservaId = @ReservaId;

        UPDATE h SET Estado = 'OCUPADA'
        FROM Habitacion h
        JOIN DetalleReserva d ON d.HabitacionId = h.HabitacionId
        WHERE d.ReservaId = @ReservaId;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_RegistrarPersona
    @Tipo VARCHAR(10),
    @Cedula NVARCHAR(20),
    @Nombre NVARCHAR(60),
    @Apellidos NVARCHAR(100),
    @Correo VARCHAR(100),
    @Telefono NVARCHAR(20) = NULL,
    @Nacionalidad NVARCHAR(30) = 'Costa Rica',
    @Puesto VARCHAR(20) = NULL,
    @Salario DECIMAL(12,2) = NULL,
    @ContrasenaHash VARCHAR(255) = NULL
WITH EXECUTE AS OWNER
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @PersonaId INT;
    BEGIN TRY
        IF @Tipo NOT IN ('HUESPED', 'EMPLEADO')
            THROW 50009, 'El tipo debe ser HUESPED o EMPLEADO.', 1;
        IF @Tipo = 'EMPLEADO' AND (@Puesto IS NULL OR @Salario IS NULL)
            THROW 50009, 'Un empleado requiere puesto y salario.', 1;
        IF EXISTS (SELECT 1 FROM Persona WHERE Correo = @Correo)
            THROW 50014, 'El correo ya está registrado.', 1;

        BEGIN TRANSACTION;

        OPEN SYMMETRIC KEY LlaveHotel DECRYPTION BY CERTIFICATE CertHotel;

        INSERT INTO Persona (Cedula, Nombre, Apellidos, Correo, Telefono)
        VALUES (ENCRYPTBYKEY(KEY_GUID('LlaveHotel'), @Cedula), @Nombre, @Apellidos, @Correo,
                ENCRYPTBYKEY(KEY_GUID('LlaveHotel'), @Telefono));
        SET @PersonaId = SCOPE_IDENTITY();

        CLOSE SYMMETRIC KEY LlaveHotel;

        IF @Tipo = 'HUESPED'
            INSERT INTO Huesped (PersonaId, Nacionalidad) VALUES (@PersonaId, @Nacionalidad);
        ELSE
            INSERT INTO Empleado (PersonaId, Puesto, Salario) VALUES (@PersonaId, @Puesto, @Salario);

        IF @ContrasenaHash IS NOT NULL
            INSERT INTO Usuario (PersonaId, Rol, ContrasenaHash)
            VALUES (@PersonaId, CASE WHEN @Tipo = 'HUESPED' THEN 'HUESPED' ELSE @Puesto END, @ContrasenaHash);

        COMMIT;
        SELECT @PersonaId AS PersonaId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        IF EXISTS (SELECT 1 FROM sys.openkeys WHERE key_name = 'LlaveHotel') CLOSE SYMMETRIC KEY LlaveHotel;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_ObtenerPersona @PersonaId INT
WITH EXECUTE AS OWNER
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        OPEN SYMMETRIC KEY LlaveHotel DECRYPTION BY CERTIFICATE CertHotel;

        SELECT p.PersonaId, p.Nombre, p.Apellidos, p.Correo,
               CONVERT(NVARCHAR(20), DECRYPTBYKEY(p.Cedula)) AS Cedula,
               CONVERT(NVARCHAR(20), DECRYPTBYKEY(p.Telefono)) AS Telefono,
               h.Nacionalidad, e.Puesto
        FROM Persona p
        LEFT JOIN Huesped h ON h.PersonaId = p.PersonaId
        LEFT JOIN Empleado e ON e.PersonaId = p.PersonaId
        WHERE p.PersonaId = @PersonaId;

        CLOSE SYMMETRIC KEY LlaveHotel;
    END TRY
    BEGIN CATCH
        IF EXISTS (SELECT 1 FROM sys.openkeys WHERE key_name = 'LlaveHotel') CLOSE SYMMETRIC KEY LlaveHotel;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_ReporteIngresos
    @Desde DATE,
    @Hasta DATE
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @Hasta < @Desde
            THROW 50031, 'La fecha final no puede ser menor que la inicial.', 1;

        SELECT FORMAT(r.FechaEntrada, 'yyyy-MM') AS Mes,
               t.Nombre AS TipoHabitacion,
               COUNT(DISTINCT r.ReservaId) AS Reservas,
               SUM(d.Noches) AS Noches,
               SUM(d.Subtotal) AS IngresoHospedaje,
               CAST(SUM(ISNULL(c.Consumos, 0) * d.Subtotal / NULLIF(th.TotalHospedaje, 0)) AS DECIMAL(12,2)) AS IngresoConsumos
        FROM Reserva r
        JOIN DetalleReserva d ON d.ReservaId = r.ReservaId
        JOIN Habitacion h ON h.HabitacionId = d.HabitacionId
        JOIN TipoHabitacion t ON t.TipoHabitacionId = h.TipoHabitacionId
        JOIN (SELECT ReservaId, SUM(Subtotal) AS TotalHospedaje
              FROM DetalleReserva GROUP BY ReservaId) th ON th.ReservaId = r.ReservaId
        LEFT JOIN (SELECT ReservaId, SUM(Cantidad * PrecioUnitario) AS Consumos
                   FROM Cargo GROUP BY ReservaId) c ON c.ReservaId = r.ReservaId
        WHERE r.Estado = 'FINALIZADA'
          AND r.FechaEntrada BETWEEN @Desde AND @Hasta
        GROUP BY FORMAT(r.FechaEntrada, 'yyyy-MM'), t.Nombre
        ORDER BY Mes, TipoHabitacion;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_ConsultarAuditoria
    @Desde DATE,
    @Hasta DATE,
    @Tabla VARCHAR(30) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @Hasta < @Desde
            THROW 50030, 'La fecha final no puede ser menor que la inicial.', 1;

        SELECT TOP (1000) AuditoriaId, Tabla, Operacion, Datos, Usuario, Fecha
        FROM Auditoria
        WHERE Fecha >= @Desde
          AND Fecha < DATEADD(DAY, 1, @Hasta)
          AND (@Tabla IS NULL OR Tabla = @Tabla)
        ORDER BY AuditoriaId DESC;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE sp_RespaldarBase
    @Carpeta NVARCHAR(260) = NULL
WITH EXECUTE AS OWNER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Archivo NVARCHAR(100), @Ruta NVARCHAR(400);
    BEGIN TRY
        IF @Carpeta IS NOT NULL
           AND (@Carpeta NOT LIKE N'[A-Za-z]:\%' OR @Carpeta LIKE N'%..%')
            THROW 50041, 'La carpeta de respaldos no es válida.', 1;

        SET @Carpeta = COALESCE(NULLIF(LTRIM(RTRIM(@Carpeta)), N''),
                                CAST(SERVERPROPERTY('InstanceDefaultBackupPath') AS NVARCHAR(260)));
        IF @Carpeta IS NULL
            THROW 50040, 'No se encontró la carpeta de respaldos de la instancia.', 1;

        SET @Archivo = N'HotelDB_' + FORMAT(SYSDATETIME(), 'yyyyMMdd_HHmmss') + N'.bak';
        SET @Ruta = @Carpeta + CASE WHEN RIGHT(@Carpeta, 1) = N'\' THEN N'' ELSE N'\' END + @Archivo;

        BACKUP DATABASE HotelDB
            TO DISK = @Ruta
            WITH COPY_ONLY, INIT, CHECKSUM,
                 NAME = N'HotelDB - respaldo desde el panel';

        SELECT @Archivo AS Archivo, @Ruta AS Ruta, SYSDATETIME() AS Fecha;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
