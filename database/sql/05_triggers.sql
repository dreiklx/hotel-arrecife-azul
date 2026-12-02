USE HotelDB;
GO

CREATE OR ALTER TRIGGER tr_Reserva_InsteadOfDelete
ON Reserva
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF EXISTS (SELECT 1 FROM deleted WHERE Estado IN ('EN_CURSO', 'FINALIZADA'))
            THROW 50010, 'No se puede eliminar una reserva EN_CURSO o FINALIZADA.', 1;

        UPDATE r SET Estado = 'CANCELADA'
        FROM Reserva r
        JOIN deleted d ON d.ReservaId = r.ReservaId
        WHERE d.Estado <> 'CANCELADA'
          AND EXISTS (SELECT 1 FROM Pago p WHERE p.ReservaId = d.ReservaId);

        DECLARE @Usuario NVARCHAR(128) =
            COALESCE(CAST(SESSION_CONTEXT(N'usuario') AS NVARCHAR(128)), SUSER_SNAME());

        INSERT INTO Auditoria (Tabla, Operacion, Datos, Usuario)
        SELECT 'Reserva', 'D',
               (SELECT x.* FROM deleted x WHERE x.ReservaId = d.ReservaId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               @Usuario
        FROM deleted d
        WHERE NOT EXISTS (SELECT 1 FROM Pago p WHERE p.ReservaId = d.ReservaId);

        DELETE dr
        FROM DetalleReserva dr
        JOIN deleted d ON d.ReservaId = dr.ReservaId
        WHERE NOT EXISTS (SELECT 1 FROM Pago p WHERE p.ReservaId = d.ReservaId);

        DELETE r
        FROM Reserva r
        JOIN deleted d ON d.ReservaId = r.ReservaId
        WHERE NOT EXISTS (SELECT 1 FROM Pago p WHERE p.ReservaId = d.ReservaId);
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER TRIGGER tr_Pago_Auditoria
ON Pago
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.PagoId = i.PagoId WHERE i.Monto <> d.Monto)
            THROW 50011, 'El monto de un pago no se puede modificar. Registre un reembolso.', 1;

        DECLARE @Usuario NVARCHAR(128) =
            COALESCE(CAST(SESSION_CONTEXT(N'usuario') AS NVARCHAR(128)), SUSER_SNAME());

        INSERT INTO Auditoria (Tabla, Operacion, Datos, Usuario)
        SELECT 'Pago', 'I', (SELECT x.* FROM inserted x WHERE x.PagoId = i.PagoId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Usuario
        FROM inserted i
        WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.PagoId = i.PagoId);

        INSERT INTO Auditoria (Tabla, Operacion, Datos, Usuario)
        SELECT 'Pago', 'U', (SELECT x.* FROM inserted x WHERE x.PagoId = i.PagoId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Usuario
        FROM inserted i
        WHERE EXISTS (SELECT 1 FROM deleted d WHERE d.PagoId = i.PagoId);

        INSERT INTO Auditoria (Tabla, Operacion, Datos, Usuario)
        SELECT 'Pago', 'D', (SELECT x.* FROM deleted x WHERE x.PagoId = d.PagoId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Usuario
        FROM deleted d
        WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.PagoId = d.PagoId);
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

IF OBJECT_ID(N'dbo.tr_Cargo_AfterInsert', N'TR') IS NOT NULL
    DROP TRIGGER dbo.tr_Cargo_AfterInsert;
GO

CREATE OR ALTER TRIGGER tr_Cargo_Totales
ON Cargo
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @Afectadas TABLE (ReservaId INT PRIMARY KEY);
        DECLARE @Impuesto DECIMAL(5,2) = (SELECT TOP 1 PorcentajeImpuesto FROM Hotel);

        INSERT INTO @Afectadas (ReservaId)
        SELECT ReservaId FROM inserted
        UNION
        SELECT ReservaId FROM deleted;

        IF EXISTS (SELECT 1 FROM @Afectadas a JOIN Reserva r ON r.ReservaId = a.ReservaId WHERE r.Estado <> 'EN_CURSO')
            THROW 50012, 'Solo se pueden modificar consumos de una reserva EN_CURSO.', 1;

        UPDATE r
        SET Total = ROUND((ISNULL(h.Hospedaje, 0) + ISNULL(c.Consumos, 0)) * (1 + @Impuesto / 100), 2)
        FROM Reserva r
        JOIN @Afectadas a ON a.ReservaId = r.ReservaId
        LEFT JOIN (SELECT ReservaId, SUM(Subtotal) AS Hospedaje
                   FROM DetalleReserva GROUP BY ReservaId) h ON h.ReservaId = r.ReservaId
        LEFT JOIN (SELECT ReservaId, SUM(Cantidad * PrecioUnitario) AS Consumos
                   FROM Cargo GROUP BY ReservaId) c ON c.ReservaId = r.ReservaId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER TRIGGER tr_Reserva_AuditoriaEstado
ON Reserva
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(Estado) RETURN;
    BEGIN TRY
        DECLARE @Usuario NVARCHAR(128) =
            COALESCE(CAST(SESSION_CONTEXT(N'usuario') AS NVARCHAR(128)), SUSER_SNAME());

        INSERT INTO Auditoria (Tabla, Operacion, Datos, Usuario)
        SELECT 'Reserva', 'U',
               (SELECT i.ReservaId,
                       d.Estado AS EstadoAnterior,
                       i.Estado AS EstadoNuevo,
                       i.Total
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               @Usuario
        FROM inserted i
        JOIN deleted d ON d.ReservaId = i.ReservaId
        WHERE i.Estado <> d.Estado;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
