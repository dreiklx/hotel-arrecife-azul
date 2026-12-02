# Instalación y ejecución de Hotel Arrecife Azul

Aplicación web (Laravel 12, PHP 8.2) con **SQL Server** (`HotelDB`) y **MongoDB** (`hotel_mongo`).

## 1. Requisitos

| Componente | Versión probada | Notas |
|---|---|---|
| PHP | 8.2 (ZTS x64 en XAMPP) | Extensiones: `sqlsrv`, `pdo_sqlsrv`, `mongodb`, `gd`, `mbstring`, `openssl`, `fileinfo`, `zip` |
| Composer | 2.x | Instala las dependencias de `vendor/` |
| SQL Server | 2019 o superior (probado con 2025) | Autenticación mixta recomendada; `sqlcmd` y ODBC Driver 17 o 18 |
| MongoDB | 6 o superior | `mongosh` para el guion de inicialización |
| PowerShell | 7 (`pwsh`) o Windows PowerShell 5.1 | Para el instalador y las pruebas |

Drivers de PHP para SQL Server: <https://learn.microsoft.com/sql/connect/php/download-drivers-php-sql-server>
Driver de MongoDB para PHP: <https://pecl.php.net/package/mongodb>
(descargue las DLL que correspondan a su versión de PHP, hilos TS/NTS y 64 bits; cópielas a `php\ext` y agregue en `php.ini` `extension=php_sqlsrv_82_ts_x64.dll`, `extension=php_pdo_sqlsrv_82_ts_x64.dll`, `extension=php_mongodb.dll`).

## 2. Configurar las conexiones (sin secretos en el repositorio)

1. Copie `.env.example` a `.env`.
2. Edite en `.env` solamente estos valores:
   - `DB_HOST`, `DB_PORT`, `DB_DATABASE` (por defecto `HotelDB`).
   - `DB_USERNAME=app_hotel` y **`DB_PASSWORD`**: escriba una contraseña propia, fuerte. El instalador la usa para crear el login `app_hotel`.
   - `MONGODB_URI` y `MONGODB_DATABASE`.
   - `RESPALDOS_CARPETA`: carpeta para los `.bak` (por ejemplo `C:\RespaldosHotel`). La cuenta del servicio de SQL Server debe poder escribir en ella y su usuario de Windows leer. Si se deja vacía se usa la carpeta de respaldos de la instancia.
3. Genere la llave de la aplicación: `php artisan key:generate`.
4. **Nunca** suba `.env` ni `database/.secretos.local` a un repositorio: ya están en `.gitignore`.

Las contraseñas de `admin_hotel`, `recep_hotel` y la llave maestra de cifrado no se escriben en ningún archivo versionado: el instalador las genera y las guarda en `database/.secretos.local` (excluido del repositorio). **Respalde ese archivo**: la llave maestra es necesaria para restaurar los datos cifrados en otro servidor.

## 3. Instalar las bases de datos

Desde la carpeta `database`:

```powershell
.\instalar_bases.ps1                 # crea todo; no modifica una base ya instalada
.\instalar_bases.ps1 -Reiniciar      # respalda HotelDB, la elimina y la recrea con datos limpios
.\instalar_bases.ps1 -ClaveDemo "OtraClave1!"   # contraseña de las cuentas de demostración
```

El instalador ejecuta, en orden, los guiones de `database/sql` (`00_crear_base` … `07_datos_demostracion`) y luego `database/mongo/hotel_mongo.js`. Es seguro repetirlo: los objetos se crean solo si no existen, los procedimientos y triggers usan `CREATE OR ALTER` y los datos de demostración no se duplican. Parámetros: `-Servidor` (por defecto `localhost`) y `-OmitirMongo`.

Los guiones también pueden ejecutarse a mano con `sqlcmd`, pero requieren las variables `ClaveMaestra`, `ClaveApp`, `ClaveAdmin`, `ClaveRecep` y `HashDemo` (variables de entorno o `-v`).

**Cuentas de demostración** (contraseña = valor de `-ClaveDemo`; por defecto `Hotel2026*`, una clave **solo de demostración**): `admin@arrecifeazul.test` (administrador), `recepcion@arrecifeazul.test` (recepción), `daniela@correo.test`, `maria@correo.test`, `jose@correo.test`, `emily@correo.test` (huéspedes). Cámbielas antes de cualquier uso real.

## 4. Instalar y ejecutar la aplicación

```powershell
composer install
php artisan storage:link
php artisan serve
```

Abra <http://127.0.0.1:8000>. El panel está en `/admin`.

## 5. Solución de problemas

- **`could not find driver`:** falta la extensión `pdo_sqlsrv` en `php.ini`; verifique con `php -m`.
- **`Login failed for user 'app_hotel'` (error 18456):** el login `app_hotel` ya existía en su instancia de SQL Server (por ejemplo, de una versión anterior del proyecto) con otra contraseña distinta a `DB_PASSWORD` de `.env`, o no existe, o está deshabilitado, o la instancia solo acepta autenticación de Windows. Desde la carpeta del proyecto, en PowerShell, ejecute con un usuario administrador de SQL Server:

  ```powershell
  pwsh -File databaseeparar_acceso_sql.ps1
  php artisan config:clear
  ```

  El script no borra datos: crea o actualiza los tres logins con las contraseñas de `.env` y `database\.secretos.local`, los habilita, vincula los usuarios de `HotelDB` a sus logins (corrige usuarios huérfanos tras restaurar un `.bak`), avisa si la instancia está en modo solo-Windows y termina con `PRUEBA OK` o `PRUEBA FALLIDA` más el estado del error 18456. Si su `HotelDB` es de una versión anterior (otra estructura), reinstálela con `database\instalar_bases.ps1 -Reiniciar` (respalda y recrea la base; también deja los logins sincronizados).
- **Restaurar `HotelDB.bak` en otra computadora:** el respaldo no incluye los logins del servidor. Después de restaurar ejecute `databaseeparar_acceso_sql.ps1`. Para leer los datos cifrados necesita la clave maestra de `database\.secretos.local`.
- **El respaldo falla o no se puede descargar:** revise los permisos de `RESPALDOS_CARPETA`.
- **No aparecen estrellas de calificación:** MongoDB no está activo o no se ejecutó el guion `hotel_mongo.js`.

