# 🌊 Testing Flowable Engine

> Un motor de procesos **Flowable** listo para pruebas en un solo comando.
> Deja tus modelos BPMN en una carpeta, levanta los contenedores y empieza a lanzar procesos. 🚀

![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)
![Flowable](https://img.shields.io/badge/Flowable-REST-0B5394)
![BPMN](https://img.shields.io/badge/BPMN-2.0-orange)

---

## ✨ ¿Qué es esto?

Este proyecto es un componente útil en un **entorno de pruebas** para sistemas de gestión de procesos de negocio (BPM). Con un único `docker compose up` obtienes:

| | Componente | Qué hace |
|---|---|---|
| ⚙️ | **`flowable-rest`** | El motor Flowable, expuesto mediante su API REST por **HTTPS** en el puerto `8888`. |
| 📦 | **`flowable-auto-deployer`** | Un pequeño contenedor que espera a que el motor esté listo y **despliega automáticamente** todos los modelos de las carpetas [`processes/`](processes/) (BPMN), [`decisions/`](decisions/) (DMN) y [`cases/`](cases/) (CMMN). |

Olvídate de subir los modelos a mano: **lo que pongas en `processes/`, `decisions/` o `cases/` estará desplegado en el motor al arrancar**.

```mermaid
flowchart LR
    A["📁 processes/ · decisions/ · cases/<br/>*.bpmn · *.dmn · *.cmmn · *.xml"] -->|montadas como volumen| B["📦 flowable-auto-deployer"]
    B -->|"1. espera a que el motor responda"| C["⚙️ flowable-rest<br/>:8888 (HTTPS)"]
    B -->|"2. despliega cada modelo (POST)"| C
    U["🧑‍💻 Tú / tus tests"] -->|API REST · HTTPS| C
    K["🔒 certs/<br/>server.crt · keystore.p12"] -.->|montada como volumen| C
    K -.-> B
```

> 🐳 El motor usa la imagen oficial [**`flowable/flowable-rest`**](https://hub.docker.com/r/flowable/flowable-rest) de Docker Hub. Allí están las variables de entorno y las opciones de configuración disponibles, por si necesitas cambiar algo: base de datos, credenciales, puertos, etc.

---

## 📋 Requisitos

- [Docker](https://docs.docker.com/get-docker/) con **Docker Compose v2** (incluido en Docker Desktop).
- El puerto **8888** libre en tu máquina.
- **openssl** para generar los certificados TLS. En Linux y macOS suele venir instalado. En Windows viene con [Git for Windows](https://git-scm.com/download/win), y el script `.bat` lo encuentra aunque no esté en el `PATH`.

Nada más. No necesitas Java, ni Maven, ni instalar Flowable. ✅

---

## 🚀 Puesta en marcha en 4 pasos

### 1️⃣ Genera los certificados TLS

El motor solo acepta conexiones **HTTPS**. Antes del primer arranque, genera un certificado autofirmado. Ejecuta el script que corresponda a tu sistema desde la raíz del proyecto:

| Sistema | Comando |
|---|---|
| 🪟 Windows (`cmd`, PowerShell o doble clic) | `scripts\generate-certs.bat` |
| 🐧 Linux, 🍎 macOS o Git Bash | `./scripts/generate-certs.sh` |

Los dos scripts hacen lo mismo y generan los mismos ficheros.

Se crea la carpeta `certs/` (ignorada por git) con:

| Fichero | Qué es | Quién lo usa |
|---|---|---|
| `server.crt` | Certificado público, válido para `localhost`, `flowable-rest` y `127.0.0.1` | Los **clientes**, para confiar en el motor |
| `server.key` | Clave privada | Nadie más: **no la compartas** |
| `keystore.p12` | Certificado + clave en formato PKCS12 (contraseña `changeit`) | El **motor** Flowable |

Solo hay que hacerlo una vez: el certificado dura 825 días. Para regenerarlo, añade `--force` al comando (`scripts\generate-certs.bat --force` o `./scripts/generate-certs.sh --force`) y reinicia el motor. Más detalles en [🔒 HTTPS y certificados](#-https-y-certificados).

### 2️⃣ Añade tus procesos

Copia tus modelos en la carpeta que corresponda a su tipo:

| Carpeta | Tipo de modelo | Extensiones admitidas |
|---|---|---|
| `processes/` | Procesos BPMN 2.0 | **`.bpmn`**, **`.xml`** |
| `decisions/` | Decisiones DMN | **`.dmn`**, **`.xml`** |
| `cases/` | Casos CMMN | **`.cmmn`**, **`.xml`** |

Se despliegan en este orden: primero DMN, después CMMN y por último BPMN.

```
TestingFlowableEngine/
├── docker-compose.yaml
├── README.md
├── scripts/
│   ├── generate-certs.bat    ← genera los certificados TLS (Windows)
│   └── generate-certs.sh     ← genera los certificados TLS (Linux, macOS, Git Bash)
├── certs/                    ← certificados generados (no se versiona)
├── decisions/                ← tablas de decisión DMN
├── cases/                    ← modelos de caso CMMN
└── processes/
    ├── mockprocess.bpmn      ← incluido de ejemplo
    └── mi-proceso.bpmn       ← ¡añade aquí los tuyos!
```

### 3️⃣ Arranca el entorno

```bash
docker compose up
```

Verás en la consola cómo el desplegador espera al motor y después sube los procesos:

```
flowable-auto-deployer  | Esperando a que el motor Flowable esté iniciado y listo...
flowable-auto-deployer  | Motor aún no disponible, reintentando en 3 segundos...
flowable-auto-deployer  | ¡Motor Flowable listo! Iniciando autodespliegue de modelos DMN, CMMN y BPMN...
flowable-auto-deployer  | --- Desplegando modelos DMN ---
flowable-auto-deployer  | --- Desplegando modelos CMMN ---
flowable-auto-deployer  | --- Desplegando modelos BPMN ---
flowable-auto-deployer  | Desplegando: /processes/mockprocess.bpmn
flowable-auto-deployer  | Autodespliegue completado con éxito.
```

> 💡 Si prefieres dejarlo en segundo plano, usa `docker compose up -d` y consulta los logs con `docker compose logs -f`.

### 4️⃣ ¡A probar!

El motor queda disponible en:

| | |
|---|---|
| 🌐 **URL base de la API** | `https://localhost:8888/flowable-rest/service` |
| 🧭 **Interfaz Swagger** | <https://localhost:8888/flowable-rest/docs/> |
| 👤 **Usuario** | `admin` |
| 🔑 **Contraseña** | `test` |

Comprueba que todo funciona:

```bash
curl --cacert certs/server.crt -u admin:test https://localhost:8888/flowable-rest/service/repository/process-definitions
```

> 🔒 `--cacert certs/server.crt` le dice a curl que confíe en el certificado autofirmado del motor. En el navegador verás un aviso de seguridad hasta que confíes en él: consulta [🔒 HTTPS y certificados](#-https-y-certificados).

---

## 🧭 Explora la API con Swagger

Mientras el motor está arrancado, puedes usar la **interfaz Swagger** en el navegador. Muestra todos los endpoints de la API REST y permite **ejecutarlos directamente**, viendo la petición y la respuesta completas. Es la forma más cómoda de depurar tus procesos. 🐞

👉 **<https://localhost:8888/flowable-rest/docs/>**

**Cómo usarla:**

1. Abre la URL en el navegador. Si te muestra un aviso de seguridad, es por el certificado autofirmado: confía en él (ver [🔒 HTTPS y certificados](#-https-y-certificados)) o acepta el aviso.
2. Pulsa **Authorize** 🔓 e introduce el usuario `admin` y la contraseña `test`.
3. Despliega cualquier endpoint, pulsa **Try it out**, rellena los parámetros y ejecuta con **Execute**.

**Especificaciones disponibles:** por defecto se carga la API de procesos (BPMN). Para ver otra, escribe su ruta en la caja de texto de la cabecera y pulsa **Explore**:

| API | Ruta de la especificación |
|---|---|
| ⚙️ Procesos (BPMN) — *por defecto* | `specfile/process/flowable-swagger-process.json` |
| 📂 Casos (CMMN) | `specfile/cmmn/flowable-swagger-cmmn.json` |
| 👥 Usuarios y grupos (IDM) | `specfile/idm/flowable-swagger-idm.json` |
| 📨 Registro de eventos | `specfile/eventregistry/flowable-swagger-eventregistry.json` |
| 📦 Aplicaciones | `specfile/app/flowable-swagger-app.json` |

> 💡 **Ideas para depurar:**
> - `GET /repository/process-definitions` comprueba que tu proceso se ha desplegado y en qué versión está.
> - `GET /runtime/process-instances/{id}/diagram` devuelve la imagen del proceso con la actividad actual resaltada. Solo funciona si el BPMN incluye la información gráfica del diagrama.
> - `GET /runtime/executions?processInstanceId=…` muestra dónde está detenida una instancia.
> - `GET /runtime/process-instances/{id}/variables` muestra las variables de una instancia.
> - `GET /history/historic-activity-instances?processInstanceId=…` muestra el recorrido completo que ha seguido una instancia.

---

## 🧪 Recetario de la API REST

Algunas llamadas habituales para probar tus procesos. Sustituye `mockprocess` por la *key* (el `id` del `<process>`) de tu propio modelo.

> 🪟 **Usuarios de Windows:** en PowerShell, escribe `curl.exe` en lugar de `curl` para usar el curl real y no el alias de PowerShell.

**📜 Listar las definiciones de proceso desplegadas**
```bash
curl --cacert certs/server.crt -u admin:test https://localhost:8888/flowable-rest/service/repository/process-definitions
```

**▶️ Iniciar una instancia de proceso**
```bash
curl --cacert certs/server.crt -u admin:test -H "Content-Type: application/json" \
     -d '{"processDefinitionKey": "mockprocess"}' \
     https://localhost:8888/flowable-rest/service/runtime/process-instances
```

**📝 Ver las tareas pendientes**
```bash
curl --cacert certs/server.crt -u admin:test https://localhost:8888/flowable-rest/service/runtime/tasks
```

**✅ Completar una tarea**
```bash
curl --cacert certs/server.crt -u admin:test -H "Content-Type: application/json" \
     -d '{"action": "complete"}' \
     https://localhost:8888/flowable-rest/service/runtime/tasks/<ID_DE_LA_TAREA>
```

**🔍 Consultar el estado del motor**
```bash
curl --cacert certs/server.crt -u admin:test https://localhost:8888/flowable-rest/service/management/engine
```

📚 Referencia completa: [documentación de la API REST de Flowable](https://www.flowable.com/open-source/docs/bpmn/ch14-REST).

---

## 🔎 Trazas de los procesos

Flowable escribe sus trazas con el sistema de logging estándar (**SLF4J + Logback**). Los procesos pueden escribir en ese mismo log **sin desplegar clases Java propias**: basta un *execution listener* de tipo `script` en Groovy, que viene incluido en la imagen.

```xml
<flowable:executionListener event="start" type="script">
  <flowable:script language="groovy"><![CDATA[
org.slf4j.LoggerFactory.getLogger("flowable.process.trace").info(
  "[{}] Mensaje de traza (processInstanceId={})",
  execution.getProcessDefinitionId(), execution.getProcessInstanceId())
]]></flowable:script>
</flowable:executionListener>
```

- Usa `event="start"` o `event="end"` para trazar la entrada o la salida de cualquier evento, tarea o pasarela.
- Dentro del script tienes disponible `execution`, con métodos como `getProcessInstanceId()`, `getCurrentActivityId()` o `getVariable("nombre")`.

Para ver solo las trazas de tus procesos:

```bash
docker compose logs -f flowable-rest | grep flowable.process.trace
```

```
INFO ... flowable.process.trace : [mockprocess:1:…] Inicio el proceso mock (processInstanceId=…, iniciador=admin)
INFO ... flowable.process.trace : [mockprocess:1:…] Inicio de la tarea humana mock 'MockHT' (…)
INFO ... flowable.process.trace : [mockprocess:1:…] Fin de la tarea humana mock 'MockHT' (…)
```

> 💡 Para ver además el detalle interno del motor, añade la variable de entorno `LOGGING_LEVEL_ORG_FLOWABLE=DEBUG` al servicio `flowable-rest` en `docker-compose.yaml`. Genera muchas trazas.

---

## 🔄 Flujo de trabajo habitual

| Quiero… | Comando |
|---|---|
| ▶️ Arrancar todo | `docker compose up -d` |
| 📄 Ver los logs | `docker compose logs -f` |
| ♻️ Volver a desplegar los modelos (tras añadir o modificar alguno) | `docker compose up flowable-auto-deployer` |
| 🧹 Empezar de cero con un motor limpio | `docker compose down && docker compose up -d` |
| ⏹️ Parar todo | `docker compose down` |

> ⚠️ **Ten en cuenta:**
> - El motor usa una **base de datos en memoria**: al eliminar el contenedor (`docker compose down`) se pierden despliegues, instancias e historial. Ideal para pruebas reproducibles. 🧼
> - Si vuelves a lanzar el desplegador sin reiniciar el motor, cada modelo se despliega de nuevo y Flowable crea una **nueva versión** de la definición. Las nuevas instancias usarán siempre la última versión.

---

## 🔒 HTTPS y certificados

El motor sirve su API **solo por HTTPS**, con el certificado autofirmado de `certs/`. Las peticiones por `http://` reciben un error `400`.

Como el certificado no lo firma una autoridad conocida, **cada cliente tiene que confiar explícitamente en `certs/server.crt`**. Así el cliente comprueba que habla con tu motor y no con otro.

| Cliente | Cómo confiar en el certificado |
|---|---|
| **curl** (también `curl.exe` de Windows) | Añade `--cacert certs/server.crt` a cada llamada |
| **Navegador** (Windows) | Importa el certificado en el almacén de confianza de tu usuario y reinicia el navegador. En PowerShell: `Import-Certificate -FilePath certs\server.crt -CertStoreLocation Cert:\CurrentUser\Root` (Windows pide confirmación). Sirve también para Edge, Chrome y clientes .NET |
| **Java** | Crea un truststore: `keytool -importcert -noprompt -file certs/server.crt -alias flowable-test -keystore truststore.p12 -storetype PKCS12 -storepass changeit`. Después arranca la JVM con `-Djavax.net.ssl.trustStore=truststore.p12 -Djavax.net.ssl.trustStorePassword=changeit` |
| **Node.js** | Variable de entorno `NODE_EXTRA_CA_CERTS=certs/server.crt` |
| **Python** (`requests`) | `requests.get(url, auth=("admin", "test"), verify="certs/server.crt")` |
| **Postman** | *Settings → Certificates → CA certificates* y selecciona `certs/server.crt` |

> ⚠️ **Evita desactivar la verificación** (`curl -k`, `verify=False`, etc.) salvo para una prueba puntual. La conexión seguiría cifrada, pero no comprobarías con quién hablas.

> ⚠️ En Java, el truststore indicado con `-Djavax.net.ssl.trustStore` **sustituye** al de la JVM. Si tu cliente también llama a servicios HTTPS públicos, importa el certificado en una copia del `cacerts` de la JVM en lugar de en un truststore vacío.

**Nombres válidos.** El certificado es válido para `localhost` y `127.0.0.1`, que usan tus clientes, y para `flowable-rest`, que usa el desplegador dentro de la red Docker. Si un cliente llega al motor por otro nombre o IP, añádelo a `subjectAltName` en los dos scripts ([`generate-certs.bat`](scripts/generate-certs.bat) y [`generate-certs.sh`](scripts/generate-certs.sh)) y regenera los certificados.

**Regenerar los certificados** (por ejemplo, al caducar o al añadir un nombre):

```bash
scripts\generate-certs.bat --force      # Windows
./scripts/generate-certs.sh --force     # Linux, macOS, Git Bash
docker compose up -d --force-recreate
```

Después, vuelve a distribuir el nuevo `server.crt` a los clientes que ya confiaban en el anterior.

---

## 🛠️ Personalización

Todo se configura en [`docker-compose.yaml`](docker-compose.yaml):

- **Credenciales** → variables `FLOWABLE_REST_APP_ADMIN_USER-ID` y `FLOWABLE_REST_APP_ADMIN_PASSWORD`. Si las cambias, actualiza también el `admin:test` que usa el desplegador en su variable `CURL`.
- **Puerto** → cambia `"8888:8888"` por, p. ej., `"9090:8888"` para exponer el motor en `https://localhost:9090`. Si quieres cambiar también el puerto **dentro** del contenedor, actualízalo en los tres sitios donde aparece: el mapeo de `ports`, la variable `SERVER_PORT` y la variable `BASE` del desplegador.
- **Contraseña del keystore** → si cambias `changeit`, cámbiala a la vez en `KEYSTORE_PASSWORD` de los dos scripts de `scripts/` y en `SERVER_SSL_KEY_STORE_PASSWORD`, y regenera los certificados.

---

## 🩺 Solución de problemas

<details>
<summary><b>El puerto 8888 ya está en uso</b></summary>

Otro servicio ocupa ese puerto. Cambia el mapeo en `docker-compose.yaml` (ver *Personalización*) o detén el otro servicio.
</details>

<details>
<summary><b>Mi proceso no aparece desplegado</b></summary>

- Comprueba que el fichero termina en `.bpmn` o `.xml` y está directamente en `processes/` (no en subcarpetas).
- Revisa la respuesta del motor en los logs: `docker compose logs flowable-auto-deployer`. Si el BPMN tiene errores, Flowable devolverá un mensaje explicando el problema.
- Asegúrate de que el proceso está marcado como ejecutable: `isExecutable="true"`.
</details>

<details>
<summary><b>El desplegador se queda esperando indefinidamente</b></summary>

El motor no ha llegado a arrancar. Revisa sus logs con `docker compose logs flowable-rest`. La causa más habitual es que falte `certs/keystore.p12`: genera los certificados con `scripts\generate-certs.bat` (Windows) o `./scripts/generate-certs.sh` y vuelve a arrancar.
</details>

<details>
<summary><b>El desplegador termina con «no se encuentra certs/server.crt»</b></summary>

No has generado los certificados. Ejecuta `scripts\generate-certs.bat` (Windows) o `./scripts/generate-certs.sh` y después `docker compose up -d --force-recreate`.
</details>

<details>
<summary><b>Error de certificado en el cliente (curl: (60), <code>PKIX path building failed</code>, <code>self-signed certificate</code>…)</b></summary>

El cliente no confía en el certificado del motor. Configúralo como se explica en [🔒 HTTPS y certificados](#-https-y-certificados). Si regeneraste los certificados, los clientes tienen que usar el `server.crt` nuevo.
</details>

<details>
<summary><b>Obtengo un error <code>400 Bad Request</code></b></summary>

Probablemente estás llamando por `http://`. El motor solo acepta `https://`.
</details>

<details>
<summary><b>Al iniciar un proceso obtengo un error de expresión</b></summary>

Si tu modelo usa expresiones que llaman a *beans* propios (por ejemplo `${miBean.metodo(execution)}`), esos beans no existen en la imagen estándar de `flowable-rest`. El despliegue funcionará, pero la ejecución fallará al evaluar la expresión. Si solo servían para escribir trazas, sustitúyelos por *listeners* Groovy como los de la sección [🔎 Trazas de los procesos](#-trazas-de-los-procesos).
</details>

---

<p align="center">Para entornos entornos de test únicamente</p>
