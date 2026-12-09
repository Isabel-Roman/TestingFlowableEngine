#!/usr/bin/env bash
# Genera un certificado TLS autofirmado para el motor Flowable y lo empaqueta
# en un keystore PKCS12 que Spring Boot puede leer.
#
# Uso (desde la raíz del proyecto, en Git Bash, Linux o macOS):
#   ./scripts/generate-certs.sh
#
# Ficheros generados en certs/ (ignorados por git):
#   server.key    clave privada (NO compartir)
#   server.crt    certificado público: es lo que deben "confiar" los clientes
#   keystore.p12  certificado + clave para Flowable (alias "flowable")

set -euo pipefail

# Evita que Git Bash convierta "/CN=..." en una ruta de Windows
export MSYS_NO_PATHCONV=1

# Trabajamos desde la raíz del proyecto con rutas relativas (compatibles con el
# openssl nativo de Windows que trae Git Bash)
cd "$(dirname "$0")/.."
CERT_DIR="certs"
KEYSTORE_PASSWORD="changeit"   # debe coincidir con SERVER_SSL_KEY_STORE_PASSWORD del docker-compose.yaml
DAYS=825

mkdir -p "$CERT_DIR"

if [ -f "$CERT_DIR/keystore.p12" ] && [ "${1:-}" != "--force" ]; then
  echo "Ya existen certificados en $CERT_DIR. Usa --force para regenerarlos."
  exit 0
fi

echo "Generando certificado autofirmado (válido $DAYS días)..."
openssl req -x509 -newkey rsa:2048 -nodes -days "$DAYS" \
  -keyout "$CERT_DIR/server.key" \
  -out "$CERT_DIR/server.crt" \
  -subj "/CN=localhost" \
  -addext "subjectAltName=DNS:localhost,DNS:flowable-rest,IP:127.0.0.1" \
  -addext "basicConstraints=critical,CA:TRUE" \
  -addext "keyUsage=critical,digitalSignature,keyEncipherment,keyCertSign" \
  -addext "extendedKeyUsage=serverAuth"

echo "Empaquetando keystore PKCS12..."
openssl pkcs12 -export \
  -in "$CERT_DIR/server.crt" \
  -inkey "$CERT_DIR/server.key" \
  -out "$CERT_DIR/keystore.p12" \
  -name flowable \
  -passout "pass:$KEYSTORE_PASSWORD"

# Los contenedores leen los ficheros con un usuario no root
chmod 644 "$CERT_DIR/server.crt" "$CERT_DIR/keystore.p12"

echo ""
echo "Certificados generados en $CERT_DIR:"
openssl x509 -in "$CERT_DIR/server.crt" -noout -subject -ext subjectAltName -enddate
