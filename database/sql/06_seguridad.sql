USE master;
GO

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'app_hotel')
    CREATE LOGIN app_hotel WITH PASSWORD = '$(ClaveApp)', DEFAULT_DATABASE = HotelDB;
ELSE
    ALTER LOGIN app_hotel WITH PASSWORD = '$(ClaveApp)', DEFAULT_DATABASE = HotelDB;
ALTER LOGIN app_hotel ENABLE;
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'admin_hotel')
    CREATE LOGIN admin_hotel WITH PASSWORD = '$(ClaveAdmin)', DEFAULT_DATABASE = HotelDB;
ELSE
    ALTER LOGIN admin_hotel WITH PASSWORD = '$(ClaveAdmin)', DEFAULT_DATABASE = HotelDB;
ALTER LOGIN admin_hotel ENABLE;
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'recep_hotel')
    CREATE LOGIN recep_hotel WITH PASSWORD = '$(ClaveRecep)', DEFAULT_DATABASE = HotelDB;
ELSE
    ALTER LOGIN recep_hotel WITH PASSWORD = '$(ClaveRecep)', DEFAULT_DATABASE = HotelDB;
ALTER LOGIN recep_hotel ENABLE;
GO

USE HotelDB;
GO

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'app_hotel')
    CREATE USER app_hotel FOR LOGIN app_hotel;
ELSE
    ALTER USER app_hotel WITH LOGIN = app_hotel;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'admin_hotel')
    CREATE USER admin_hotel FOR LOGIN admin_hotel;
ELSE
    ALTER USER admin_hotel WITH LOGIN = admin_hotel;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'recep_hotel')
    CREATE USER recep_hotel FOR LOGIN recep_hotel;
ELSE
    ALTER USER recep_hotel WITH LOGIN = recep_hotel;

IF DATABASE_PRINCIPAL_ID('rol_aplicacion') IS NULL CREATE ROLE rol_aplicacion;
IF DATABASE_PRINCIPAL_ID('rol_administrador') IS NULL CREATE ROLE rol_administrador;
IF DATABASE_PRINCIPAL_ID('rol_recepcion') IS NULL CREATE ROLE rol_recepcion;
GO

IF IS_ROLEMEMBER('rol_aplicacion', 'app_hotel') = 0 ALTER ROLE rol_aplicacion ADD MEMBER app_hotel;
IF IS_ROLEMEMBER('rol_administrador', 'admin_hotel') = 0 ALTER ROLE rol_administrador ADD MEMBER admin_hotel;
IF IS_ROLEMEMBER('rol_recepcion', 'recep_hotel') = 0 ALTER ROLE rol_recepcion ADD MEMBER recep_hotel;
GO

GRANT SELECT, INSERT, UPDATE, DELETE ON SCHEMA::dbo TO rol_aplicacion;
GRANT EXECUTE ON SCHEMA::dbo TO rol_aplicacion;

GRANT SELECT, INSERT, UPDATE, DELETE ON SCHEMA::dbo TO rol_administrador;
GRANT EXECUTE ON SCHEMA::dbo TO rol_administrador;

GRANT EXECUTE ON sp_CrearReserva TO rol_recepcion;
GRANT EXECUTE ON sp_CheckIn TO rol_recepcion;
GRANT EXECUTE ON sp_CheckOut TO rol_recepcion;
GRANT EXECUTE ON sp_CancelarReserva TO rol_recepcion;
GRANT EXECUTE ON sp_Cargo_Insertar TO rol_recepcion;
GRANT EXECUTE ON sp_Cargo_Obtener TO rol_recepcion;
GRANT EXECUTE ON sp_RegistrarPersona TO rol_recepcion;
GRANT EXECUTE ON sp_ObtenerPersona TO rol_recepcion;
GRANT EXECUTE ON sp_Habitacion_Obtener TO rol_recepcion;
GRANT EXECUTE ON sp_ReporteIngresos TO rol_recepcion;

DENY INSERT, UPDATE, DELETE ON Auditoria TO rol_aplicacion, rol_administrador, rol_recepcion;
DENY SELECT ON Auditoria TO rol_aplicacion, rol_recepcion;

DENY VIEW DEFINITION ON SYMMETRIC KEY::LlaveHotel TO rol_aplicacion, rol_administrador, rol_recepcion;
DENY VIEW DEFINITION ON CERTIFICATE::CertHotel TO rol_aplicacion, rol_administrador, rol_recepcion;
GO
