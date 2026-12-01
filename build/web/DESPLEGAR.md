# Cómo publicar la página de Neo Strings

Esta carpeta (`build/web`) es la web completa, lista para subir:

```
index.html              página de presentación
media/                  logo, capturas y tráiler (trailer.webm)
downloads/
  NeoStrings_Setup.exe  instalador (se genera con Inno Setup)
  NeoStrings_Windows.zip  versión portable de Windows
  NeoStrings_Linux.tar.gz versión para Linux (64 bits)
```

Todos los botones de descarga apuntan a `downloads/`. Si subes los archivos a
otro sitio, cambia los enlaces del bloque `DOWNLOADS` al principio de
`index.html`.

Este archivo (`DESPLEGAR.md`) puedes borrarlo o dejarlo; no aparece en la página.

## Opción A: GitHub Pages (gratis, recomendada)

1. Crea una cuenta en github.com y un repositorio nuevo, por ejemplo `neo-strings`.
2. En el repositorio pulsa **Add file → Upload files** y arrastra **todo el
   contenido** de esta carpeta (`index.html`, `media` y `downloads`).
3. Ve a **Settings → Pages**. En *Source* elige **Deploy from a branch**, rama
   `main`, carpeta `/ (root)`, y pulsa **Save**.
4. En uno o dos minutos la página estará en
   `https://TU-USUARIO.github.io/neo-strings/`.

GitHub admite archivos de hasta 100 MB. El instalador, el `.zip` y el vídeo
están por debajo de ese límite; con más de 50 MB solo aparece un aviso.

**Si en el futuro los archivos pasan de 100 MB**, súbelos a un *Release* y no
a la página:
1. En el repositorio ve a **Releases → Create a new release**, ponle una
   etiqueta (`v1.0`) y adjunta el `.exe` y el `.zip`.
2. Copia los enlaces de descarga que te da GitHub.
3. Pégalos en el bloque `DOWNLOADS` de `index.html`.

## Opción B: Netlify (gratis, sin usar Git)

1. Entra en <https://app.netlify.com/drop> con tu cuenta.
2. Arrastra la carpeta `web` completa a la página.
3. Netlify te da una dirección (`algo.netlify.app`) que puedes renombrar en
   *Site configuration*.

## Probar la página en tu PC antes de subirla

Desde la carpeta del proyecto (`nuevo-proyecto-de-juego`):

```
node tools/serve_web.js
```

Luego abre <http://localhost:8086/>. Si abres `index.html` con doble clic,
casi todo funciona igual, pero los tamaños de descarga no se calculan.

## Al sacar una versión nueva del juego

1. Exporta en Godot (**Proyecto → Exportar → Windows Desktop**).
2. Vuelve a crear el `.zip` y el instalador (compila
   `installer/neo_strings.iss` con Inno Setup). Para Linux exporta el preset
   **Linux** y empaqueta `NeoStrings.x86_64` + `LEEME.txt` en un `.tar.gz`
   dentro de una carpeta `NeoStrings/`.
3. Sustituye los archivos de `downloads/` y vuelve a subirlos.
4. Si quieres, cambia la versión (`v1.0`) en `index.html` y `AppVersion` en el
   `.iss`.
