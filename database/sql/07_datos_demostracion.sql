USE HotelDB;
GO

IF EXISTS (SELECT 1 FROM Hotel)
BEGIN
    PRINT 'Los datos de demostración ya existen; no se insertó nada.';
    SET NOEXEC ON;
END
GO

INSERT INTO Hotel (Nombre, Descripcion, LogoUrl, Direccion, Latitud, Longitud, Telefono, Correo)
VALUES ('Hotel Arrecife Azul', 'Hotel de 6 habitaciones a 100 metros de playa Cocles.', '/storage/logo.png',
        'Playa Cocles, Puerto Viejo, Limón', 9.646700, -82.738700, '2750-0000', 'reservas@arrecifeazul.test');

INSERT INTO ImagenSitio (HotelId, Tipo, Titulo, ImagenUrl, Orden) VALUES
 (1, 'SLIDE',   'Su refugio en el Caribe', '/storage/slides/exterior.jpg', 1),
 (1, 'SLIDE',   'Suites frente al mar',    '/storage/slides/piscina-noche.jpg', 2),
 (1, 'GALERIA', 'Piscina',                 '/storage/galeria/piscina.jpg', 1),
 (1, 'GALERIA', 'Desayuno caribeño',       '/storage/galeria/desayuno.jpg', 2);

INSERT INTO TipoHabitacion (Nombre, Descripcion, Capacidad, PrecioNoche, FotoUrl) VALUES
 ('Estándar', 'Habitación con vista al jardín.',       2, 45000, '/storage/habitaciones/estandar.jpg'),
 ('Superior', 'Más espacio y terraza privada.',        3, 62000, '/storage/habitaciones/superior.jpg'),
 ('Suite',    'Balcón frente al mar y sala de estar.', 2, 98000, '/storage/habitaciones/suite.jpg');

INSERT INTO Habitacion (TipoHabitacionId, Numero, Piso) VALUES
 (1, '101', 1), (1, '102', 1), (2, '201', 2), (2, '202', 2), (3, '301', 3), (3, '302', 3);

INSERT INTO Servicio (Nombre, Precio) VALUES
 ('Desayuno', 7500), ('Cena', 12000), ('Lavandería', 6000), ('Tour a Cahuita', 25000);
GO

DECLARE @Hash VARCHAR(255) = '$(HashDemo)';
EXEC sp_RegistrarPersona 'EMPLEADO', '1-1111-1111', 'Laura', 'Mora Vargas', 'admin@arrecifeazul.test',
     '8811-0001', NULL, 'ADMINISTRADOR', 1200000, @Hash;
EXEC sp_RegistrarPersona 'EMPLEADO', '7-0222-0222', 'Carlos', 'Jiménez Solano', 'recepcion@arrecifeazul.test',
     '8811-0002', NULL, 'RECEPCIONISTA', 650000, @Hash;
EXEC sp_RegistrarPersona 'HUESPED', '1-0501-0101', 'María', 'Rodríguez Castro', 'maria@correo.test', '8700-0101', 'Costa Rica', NULL, NULL, @Hash;
EXEC sp_RegistrarPersona 'HUESPED', '2-0602-0202', 'José', 'Vargas Alfaro', 'jose@correo.test', '8700-0102', 'Costa Rica', NULL, NULL, @Hash;
EXEC sp_RegistrarPersona 'HUESPED', 'X1234567', 'Emily', 'Johnson', 'emily@correo.test', '+1 555 0103', 'Estados Unidos', NULL, NULL, @Hash;
EXEC sp_RegistrarPersona 'HUESPED', '3-0703-0303', 'Daniela', 'Solís Méndez', 'daniela@correo.test', '8700-0104', 'Costa Rica', NULL, NULL, @Hash;
GO

DECLARE @Hoy DATE = CAST(GETDATE() AS DATE);
INSERT INTO Reserva (PersonaId, FechaEntrada, FechaSalida, CantPersonas, Estado, Total) VALUES
 (3, DATEADD(DAY, -50, @Hoy), DATEADD(DAY, -47, @Hoy), 2, 'FINALIZADA', 152550),
 (4, DATEADD(DAY, -40, @Hoy), DATEADD(DAY, -38, @Hoy), 3, 'FINALIZADA', 140120),
 (5, DATEADD(DAY, -30, @Hoy), DATEADD(DAY, -26, @Hoy), 2, 'FINALIZADA', 442960),
 (6, DATEADD(DAY, -20, @Hoy), DATEADD(DAY, -19, @Hoy), 1, 'FINALIZADA', 50850),
 (3, DATEADD(DAY, -10, @Hoy), DATEADD(DAY,  -7, @Hoy), 2, 'FINALIZADA', 332220);

INSERT INTO DetalleReserva (ReservaId, HabitacionId, Noches, PrecioNoche, Subtotal) VALUES
 (1, 1, 3, 45000, 135000), (2, 3, 2, 62000, 124000), (3, 5, 4, 98000, 392000),
 (4, 2, 1, 45000,  45000), (5, 6, 3, 98000, 294000);

INSERT INTO Pago (ReservaId, Tipo, Metodo, Monto) VALUES
 (1, 'PAGO', 'TARJETA', 152550), (2, 'PAGO', 'SINPE', 140120), (3, 'PAGO', 'TARJETA', 442960),
 (4, 'PAGO', 'EFECTIVO', 50850), (5, 'PAGO', 'SINPE', 332220);

DECLARE @E DATE = @Hoy, @S DATE = DATEADD(DAY, 2, @Hoy);
EXEC sp_CrearReserva 6, 3, @E, @S, 2, 50000, 'SINPE';
EXEC sp_CheckIn 6;
EXEC sp_Cargo_Insertar 6, 1, 2;
SELECT @E = DATEADD(DAY, 5, @Hoy), @S = DATEADD(DAY, 8, @Hoy);
EXEC sp_CrearReserva 4, 2, @E, @S, 2;
GO

SET NOEXEC OFF;
GO

