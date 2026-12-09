@echo off
rem Genera un certificado TLS autofirmado para el motor Flowable y lo empaqueta
rem en un keystore PKCS12 que Spring Boot puede leer.
rem Equivalente para Windows (cmd / PowerShell / doble clic) de generate-certs.sh.
rem
rem Uso (desde cualquier carpeta):
rem   scripts\generate-certs.bat
rem   scripts\generate-certs.bat --force     (regenera aunque ya existan)
rem
rem Ficheros generados en certs\ (ignorados por git):
rem   server.key    clave privada (NO compartir)
rem   server.crt    certificado publico: es lo que deben "confiar" los clientes
rem   keystore.p12  certificado + clave para Flowable (alias "flowable")
rem
rem Necesita openssl: lo busca en el PATH y, si no esta, dentro de Git for Windows.

setlocal EnableExtensions

rem Debe coincidir con SERVER_SSL_KEY_STORE_PASSWORD del docker-compose.yaml
set "KEYSTORE_PASSWORD=changeit"
set "DAYS=825"

rem Trabajamos desde la raiz del proyecto
cd /d "%~dp0.."
set "CERT_DIR=certs"

rem --- Localizar openssl ---------------------------------------------------
set "OPENSSL="
for /f "delims=" %%i in ('where openssl 2^>nul') do if not defined OPENSSL set "OPENSSL=%%i"

if not defined OPENSSL (
  for /f "delims=" %%g in ('where git 2^>nul') do if not defined GIT_EXE set "GIT_EXE=%%g"
)
if not defined OPENSSL if defined GIT_EXE (
  for %%d in ("%GIT_EXE%\..\..") do set "GIT_ROOT=%%~fd"
)
if not defined OPENSSL if defined GIT_ROOT (
  for %%p in (ucrt64\bin mingw64\bin usr\bin) do (
    if not defined OPENSSL if exist "%GIT_ROOT%\%%p\openssl.exe" set "OPENSSL=%GIT_ROOT%\%%p\openssl.exe"
  )
)
if not defined OPENSSL (
  echo ERROR: no se encuentra openssl.
  echo Instala Git for Windows ^(https://git-scm.com/download/win^), que lo incluye,
  echo o anade openssl.exe al PATH.
  exit /b 1
)
echo Usando openssl: %OPENSSL%

rem --- Generar certificados ------------------------------------------------
if not exist "%CERT_DIR%" mkdir "%CERT_DIR%"

if exist "%CERT_DIR%\keystore.p12" if /i not "%~1"=="--force" (
  echo Ya existen certificados en %CERT_DIR%. Usa --force para regenerarlos.
  exit /b 0
)

echo Generando certificado autofirmado ^(valido %DAYS% dias^)...
"%OPENSSL%" req -x509 -newkey rsa:2048 -nodes -days %DAYS% ^
  -keyout "%CERT_DIR%\server.key" ^
  -out "%CERT_DIR%\server.crt" ^
  -subj "/CN=localhost" ^
  -addext "subjectAltName=DNS:localhost,DNS:flowable-rest,IP:127.0.0.1" ^
  -addext "basicConstraints=critical,CA:TRUE" ^
  -addext "keyUsage=critical,digitalSignature,keyEncipherment,keyCertSign" ^
  -addext "extendedKeyUsage=serverAuth"
if errorlevel 1 (
  echo ERROR: no se pudo generar el certificado.
  exit /b 1
)

echo Empaquetando keystore PKCS12...
"%OPENSSL%" pkcs12 -export ^
  -in "%CERT_DIR%\server.crt" ^
  -inkey "%CERT_DIR%\server.key" ^
  -out "%CERT_DIR%\keystore.p12" ^
  -name flowable ^
  -passout "pass:%KEYSTORE_PASSWORD%"
if errorlevel 1 (
  echo ERROR: no se pudo generar el keystore.
  exit /b 1
)

echo.
echo Certificados generados en %CERT_DIR%:
"%OPENSSL%" x509 -in "%CERT_DIR%\server.crt" -noout -subject -ext subjectAltName -enddate

endlocal
exit /b 0
