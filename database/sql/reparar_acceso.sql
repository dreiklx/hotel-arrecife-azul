USE master;
GO

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'app_hotel')
    CREATE LOGIN app_hotel WITH PASSWORD = '$(ClaveApp)', DEFAULT_DATABASE = master;
ELSE
    ALTER LOGIN app_hotel WITH PASSWORD = '$(ClaveApp)';
ALTER LOGIN app_hotel ENABLE;
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'admin_hotel')
    CREATE LOGIN admin_hotel WITH PASSWORD = '$(ClaveAdmin)', DEFAULT_DATABASE = master;
ELSE
    ALTER LOGIN admin_hotel WITH PASSWORD = '$(ClaveAdmin)';
ALTER LOGIN admin_hotel ENABLE;
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'recep_hotel')
    CREATE LOGIN recep_hotel WITH PASSWORD = '$(ClaveRecep)', DEFAULT_DATABASE = master;
ELSE
    ALTER LOGIN recep_hotel WITH PASSWORD = '$(ClaveRecep)';
ALTER LOGIN recep_hotel ENABLE;
GO

IF DB_ID('HotelDB') IS NOT NULL
BEGIN
    EXEC (N'USE HotelDB;
        IF DATABASE_PRINCIPAL_ID(''app_hotel'') IS NULL CREATE USER app_hotel FOR LOGIN app_hotel; ELSE ALTER USER app_hotel WITH LOGIN = app_hotel;
        IF DATABASE_PRINCIPAL_ID(''admin_hotel'') IS NULL CREATE USER admin_hotel FOR LOGIN admin_hotel; ELSE ALTER USER admin_hotel WITH LOGIN = admin_hotel;
        IF DATABASE_PRINCIPAL_ID(''recep_hotel'') IS NULL CREATE USER recep_hotel FOR LOGIN recep_hotel; ELSE ALTER USER recep_hotel WITH LOGIN = recep_hotel;
        IF DATABASE_PRINCIPAL_ID(''rol_aplicacion'') IS NOT NULL AND IS_ROLEMEMBER(''rol_aplicacion'', ''app_hotel'') = 0 ALTER ROLE rol_aplicacion ADD MEMBER app_hotel;
        IF DATABASE_PRINCIPAL_ID(''rol_administrador'') IS NOT NULL AND IS_ROLEMEMBER(''rol_administrador'', ''admin_hotel'') = 0 ALTER ROLE rol_administrador ADD MEMBER admin_hotel;
        IF DATABASE_PRINCIPAL_ID(''rol_recepcion'') IS NOT NULL AND IS_ROLEMEMBER(''rol_recepcion'', ''recep_hotel'') = 0 ALTER ROLE rol_recepcion ADD MEMBER recep_hotel;
        ALTER LOGIN app_hotel WITH DEFAULT_DATABASE = HotelDB;');
END
GO
