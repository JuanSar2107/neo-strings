# Subir Neo Strings a GitHub y desplegar la página en Coolify

La página (`build/web`) se sirve con **nginx** dentro de un contenedor Docker.
Coolify lo construye a partir del repositorio de GitHub y le pone HTTPS y tu
dominio automáticamente.

```
Neo Strings/
├── docker-compose.yml        el que usa Coolify (servicio "web", puerto 80)
├── docker-compose.local.yml  solo para probar en tu PC (puerto 8080)
├── Dockerfile                nginx + la carpeta build/web
├── docker/nginx.conf         caché, descargas, cabeceras y /healthz
├── .dockerignore             la imagen solo incluye build/web y docker/
├── .gitignore                excluye las copias de 125 MB y cachés
├── build/web/                la página: index.html, media/, downloads/
└── nuevo-proyecto-de-juego/  el proyecto de Godot (código fuente del juego)
```

---

## 1. Subir el proyecto a GitHub

El repositorio ocupa unos **242 MB**. Todos los archivos pesan menos de 100 MB,
que es el límite de GitHub. Al subir el `.zip` de Windows (52 MB) GitHub muestra
un aviso de "archivo grande": es normal y no impide la subida.

### 1.1 Crear el repositorio en GitHub

1. Entra en <https://github.com/new>.
2. Nombre: por ejemplo `neo-strings`.
3. Elige **Private** o **Public**:
   - **Public**: Coolify puede leerlo sin configurar nada más.
   - **Private**: hay que conectar Coolify con GitHub (paso 2.2).
4. **No** marques "Add a README", ".gitignore" ni licencia: el repositorio
   tiene que estar vacío.
5. Pulsa **Create repository** y copia la dirección que te muestra, por ejemplo
   `https://github.com/TU-USUARIO/neo-strings.git`.

### 1.2 Subir los archivos (PowerShell)

Abre PowerShell en la carpeta `Neo Strings` y ejecuta, uno por uno:

```powershell
cd "$env:USERPROFILE\Documents\Neo Strings"
```

```powershell
git init -b main
```

```powershell
git add .
```

```powershell
git commit -m "Neo Strings v1.0: juego, página web y despliegue con Docker"
```

```powershell
git remote add origin https://github.com/TU-USUARIO/neo-strings.git
```

```powershell
git push -u origin main
```

La primera vez, `git push` abre una ventana del navegador para iniciar sesión en
GitHub (Git Credential Manager). Después ya no lo vuelve a pedir. La subida tarda
unos minutos por el tamaño.

Para comprobar que no se suben las copias grandes, antes del commit puedes
ejecutar `git status`. No deben aparecer `build/windows/` ni `build/linux/`.

---

## 2. Desplegar en Coolify

Necesitas un servidor con Coolify instalado y un dominio (o subdominio) cuyo DNS
puedas editar.

### 2.1 Apuntar el dominio al servidor

En el panel de tu proveedor de dominio crea un registro **A**:

| Tipo | Nombre | Valor |
|------|--------|-------|
| A | `neostrings` (o `@` para el dominio principal) | la IP de tu servidor Coolify |

### 2.2 Crear el recurso en Coolify

1. En Coolify: **Projects → (tu proyecto) → + New → Resource**.
2. Elige el origen del código:
   - Repositorio **público** → **Public Repository** y pega la URL de GitHub.
   - Repositorio **privado** → **Private Repository (with GitHub App)**. Si es la
     primera vez, Coolify te guía para crear la GitHub App y darle acceso al
     repositorio `neo-strings`.
3. Configura:
   - **Branch**: `main`
   - **Build Pack**: **Docker Compose**
   - **Base Directory**: `/`
   - **Docker Compose Location**: `/docker-compose.yml`
4. Pulsa **Continue**. Coolify lee el `docker-compose.yml` y muestra el servicio
   **web**.
5. En el servicio **web**, en **Domains**, escribe tu dominio con `https://`,
   por ejemplo:
   ```
   https://neostrings.tudominio.com
   ```
   El contenedor escucha en el puerto 80, el que Coolify usa por defecto, así
   que no hace falta añadir puerto.
6. Pulsa **Deploy**.

Coolify clona el repositorio, construye la imagen (unos segundos: solo copia la
página) y obtiene el certificado HTTPS de Let's Encrypt. Cuando el estado pase a
**Running (healthy)**, abre tu dominio.

> **Alternativa más simple:** en el paso 3 puedes elegir el Build Pack
> **Dockerfile** en vez de Docker Compose, con *Ports Exposes* = `80`. Funciona
> igual; el compose es útil si más adelante quieres añadir otros servicios.

### 2.3 Comprobar que todo funciona

- `https://TU-DOMINIO/` → la página.
- `https://TU-DOMINIO/healthz` → responde `ok` (lo usa Coolify para saber que
  el contenedor está sano).
- Los botones de descarga deben bajar `NeoStrings_Setup.exe`,
  `NeoStrings_Windows.zip` y `NeoStrings_Linux.tar.gz`.
- El tráiler debe reproducirse y poder adelantarse.

Si algo falla, mira **Deployments → (el último) → Logs** en Coolify.

### 2.4 Despliegue automático

Si conectaste el repositorio con la **GitHub App**, cada `git push` a `main`
despliega solo. Con un repositorio público sin App, activa
**Webhooks → GitHub** en la configuración del recurso, o pulsa **Redeploy**
a mano.

---

## 3. Publicar una versión nueva del juego

1. Exporta en Godot (**Proyecto → Exportar**: *Windows Desktop* y *Linux*).
2. Regenera las descargas: el `.zip`, el instalador (compila
   `nuevo-proyecto-de-juego/installer/neo_strings.iss` con Inno Setup) y el
   `.tar.gz` de Linux. Cópialas en `build/web/downloads/`.
3. Sube los cambios:
   ```powershell
   git add .
   ```
   ```powershell
   git commit -m "Neo Strings v1.1"
   ```
   ```powershell
   git push
   ```
4. Coolify vuelve a desplegar y la página sirve los archivos nuevos.

Cada versión con descargas nuevas añade unos 140 MB al historial del repositorio.
Si con el tiempo crece demasiado, puedes subir los instaladores a
**GitHub Releases** y apuntar los enlaces del bloque `DOWNLOADS` de
`build/web/index.html` a esas URLs. Así las descargas dejan de ir dentro del
repositorio.

---

## 4. Probar el contenedor en tu PC (opcional)

Con Docker Desktop instalado:

```powershell
docker compose -f docker-compose.yml -f docker-compose.local.yml up --build
```

y abre <http://localhost:8080>. Para pararlo pulsa `Ctrl+C`.
