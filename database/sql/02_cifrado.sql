USE HotelDB;
GO

IF NOT EXISTS (SELECT 1 FROM sys.symmetric_keys WHERE name = '##MS_DatabaseMasterKey##')
    CREATE MASTER KEY ENCRYPTION BY PASSWORD = '$(ClaveMaestra)';
GO

IF NOT EXISTS (SELECT 1 FROM sys.certificates WHERE name = 'CertHotel')
    CREATE CERTIFICATE CertHotel WITH SUBJECT = 'Datos personales HotelDB';
GO

IF NOT EXISTS (SELECT 1 FROM sys.symmetric_keys WHERE name = 'LlaveHotel')
    CREATE SYMMETRIC KEY LlaveHotel WITH ALGORITHM = AES_256 ENCRYPTION BY CERTIFICATE CertHotel;
GO
