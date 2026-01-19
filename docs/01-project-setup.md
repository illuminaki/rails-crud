# 01 - Configuración del Proyecto Rails 7.2

## ¿Qué vamos a hacer?

Vamos a crear un nuevo proyecto de Ruby on Rails 7.2 configurado con:
- PostgreSQL como base de datos
- Tailwind CSS para estilos
- Configuración lista para desarrollo

## Conceptos Importantes

### ¿Qué es Rails?
Rails es un framework web que sigue el patrón MVC (Modelo-Vista-Controlador):
- **Modelo**: Maneja la lógica de datos y base de datos
- **Vista**: Lo que el usuario ve (HTML, CSS)
- **Controlador**: Conecta modelos y vistas, maneja la lógica

### ¿Por qué PostgreSQL?
- Base de datos robusta y confiable
- Excelente para producción
- Soporta características avanzadas

### ¿Por qué Tailwind CSS?
- Framework CSS moderno y utility-first
- Rápido para prototipar
- Muy popular en la comunidad Rails

## Paso a Paso

### Paso 1: Verificar Requisitos

Antes de empezar, verifica que tienes todo instalado:

```bash
# Verificar Ruby (debe ser 3.2 o superior)
ruby -v

# Verificar Rails (debe ser 7.2 o superior)
rails -v

# Verificar PostgreSQL
psql --version

# Verificar Node.js
node -v

# Verificar Yarn
yarn -v
```

**¿Por qué verificamos esto?**
- Rails necesita Ruby para funcionar
- PostgreSQL debe estar instalado antes de crear el proyecto
- Node.js y Yarn son necesarios para Tailwind CSS

### Paso 2: Crear el Proyecto

```bash
# Crear nuevo proyecto Rails con PostgreSQL y Tailwind
rails new biblioteca -d postgresql --css tailwind

# Entrar al directorio del proyecto
cd biblioteca
```

**Explicación del comando:**
- `rails new` - Crea un nuevo proyecto Rails
- `biblioteca` - Nombre de tu aplicación
- `-d postgresql` - Usa PostgreSQL en lugar de SQLite (base de datos por defecto)
- `--css tailwind` - Configura Tailwind CSS automáticamente

**¿Qué archivos se crearon?**
- `app/` - Código de tu aplicación (modelos, vistas, controladores)
- `config/` - Configuración (base de datos, rutas)
- `db/` - Migraciones y esquema de base de datos
- `Gemfile` - Dependencias de Ruby (como package.json en Node)

### Paso 3: Configurar la Base de Datos

```bash
# Abrir archivo de configuración de base de datos
# config/database.yml
```

Edita el archivo `config/database.yml` para configurar PostgreSQL:

```yaml
default: &default
  adapter: postgresql
  encoding: unicode
  pool: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>
  username: <%= ENV.fetch("POSTGRES_USER") { "tu_usuario_postgres" } %>
  password: <%= ENV.fetch("POSTGRES_PASSWORD") { "tu_password" } %>
  host: <%= ENV.fetch("POSTGRES_HOST") { "localhost" } %>

development:
  <<: *default
  database: biblioteca_development

test:
  <<: *default
  database: biblioteca_test

production:
  <<: *default
  database: biblioteca_production
```

**¿Por qué esta configuración?**
- `adapter: postgresql` - Le dice a Rails que use PostgreSQL
- `encoding: unicode` - Soporta caracteres especiales (ñ, acentos)
- `pool: 5` - Número de conexiones simultáneas a la base de datos
- `username/password` - Credenciales de PostgreSQL
- Tres ambientes: development (desarrollo), test (pruebas), production (producción)

### Paso 4: Crear la Base de Datos

```bash
# Crear las bases de datos
rails db:create
```

**¿Qué hace este comando?**
- Crea `biblioteca_development` en PostgreSQL
- Crea `biblioteca_test` en PostgreSQL
- Si ves "Database created successfully", ¡todo está bien!

**Errores comunes:**
- `FATAL: role "usuario" does not exist` → Tu usuario de PostgreSQL no existe
- `connection refused` → PostgreSQL no está corriendo (`sudo service postgresql start`)

### Paso 5: Verificar que Tailwind está Configurado

```bash
# Ver el archivo de configuración de Tailwind
cat config/tailwind.config.js
```

Deberías ver algo como:

```javascript
module.exports = {
  content: [
    './app/views/**/*.html.erb',
    './app/helpers/**/*.rb',
    './app/assets/stylesheets/**/*.css',
    './app/javascript/**/*.js'
  ]
}
```

**¿Qué significa esto?**
- Tailwind buscará clases CSS en estos archivos
- Generará solo el CSS que realmente uses (optimización)

### Paso 6: Iniciar el Servidor

```bash
# Iniciar el servidor de desarrollo
bin/dev
```

**¿Qué hace `bin/dev`?**
- Inicia el servidor Rails (puerto 3000)
- Inicia el proceso de Tailwind CSS (compila estilos)
- Ambos procesos corren simultáneamente

**Alternativa (si bin/dev no funciona):**
```bash
# Terminal 1: Servidor Rails
rails server

# Terminal 2: Tailwind CSS
rails tailwindcss:watch
```

### Paso 7: Verificar que Todo Funciona

1. Abre tu navegador en `http://localhost:3000`
2. Deberías ver la página de bienvenida de Rails
3. Si ves "Yay! You're on Rails!", ¡todo está funcionando!

## Personalizar la Página de Inicio

Vamos a crear una página de inicio personalizada para verificar que Tailwind funciona:

### Crear un Controlador de Páginas

```bash
# Generar un controlador para páginas estáticas
rails generate controller Pages home
```

**¿Qué hace este comando?**
- Crea `app/controllers/pages_controller.rb`
- Crea `app/views/pages/home.html.erb`
- Añade una ruta en `config/routes.rb`

### Configurar como Página de Inicio

Edita `config/routes.rb`:

```ruby
Rails.application.routes.draw do
  # Define la raíz de la aplicación
  root "pages#home"
  
  get "pages/home"
end
```

**¿Qué significa esto?**
- `root "pages#home"` - Cuando visites `http://localhost:3000`, verás `pages#home`
- `pages#home` significa: controlador `Pages`, acción `home`

### Editar la Vista con Tailwind

Edita `app/views/pages/home.html.erb`:

```erb
<div class="min-h-screen bg-gradient-to-br from-blue-500 to-purple-600 flex items-center justify-center">
  <div class="bg-white rounded-lg shadow-2xl p-8 max-w-md">
    <h1 class="text-4xl font-bold text-gray-800 mb-4">
      ¡Bienvenido a Rails 7.2!
    </h1>
    <p class="text-gray-600 mb-6">
      Tu proyecto está configurado con PostgreSQL y Tailwind CSS.
    </p>
    <div class="bg-green-100 border-l-4 border-green-500 p-4">
      <p class="text-green-700 font-semibold">
        Configuración exitosa
      </p>
    </div>
  </div>
</div>
```

**¿Qué hacen estas clases de Tailwind?**
- `min-h-screen` - Altura mínima de toda la pantalla
- `bg-gradient-to-br` - Gradiente de fondo
- `flex items-center justify-center` - Centra el contenido
- `rounded-lg shadow-2xl` - Bordes redondeados y sombra
- `text-4xl font-bold` - Texto grande y negrita

### Verificar

1. Recarga `http://localhost:3000`
2. Deberías ver una página con fondo degradado y una tarjeta blanca
3. Si los estilos se aplican, ¡Tailwind está funcionando!

## Gemas Útiles para Añadir

Edita el `Gemfile` y añade estas gemas útiles:

```ruby
# Gemfile

group :development, :test do
  # Debugging
  gem "debug", platforms: %i[ mri windows ]
  
  # Better error pages
  gem "better_errors"
  gem "binding_of_caller"
end

group :development do
  # Preview emails in browser
  gem "letter_opener"
  
  # Annotate models with schema info
  gem "annotate"
end
```

Luego instala:

```bash
# Instalar las nuevas gemas
bundle install
```

**¿Para qué sirven estas gemas?**
- `better_errors` - Páginas de error más informativas
- `letter_opener` - Ver emails en el navegador (desarrollo)
- `annotate` - Añade comentarios automáticos a los modelos con el esquema

## Checklist de Verificación

Antes de continuar, asegúrate de que:

- [ ] `rails -v` muestra Rails 7.2+
- [ ] `rails db:create` se ejecutó sin errores
- [ ] `bin/dev` inicia sin problemas
- [ ] `http://localhost:3000` muestra tu página personalizada
- [ ] Los estilos de Tailwind se aplican correctamente
- [ ] No hay errores en la consola del servidor

## Solución de Problemas Comunes

### Error: "Could not connect to server"
```bash
# Iniciar PostgreSQL
sudo service postgresql start

# Verificar que está corriendo
sudo service postgresql status
```

### Error: "Yarn not found"
```bash
# Instalar Yarn
npm install -g yarn
```

### Error: "Webpacker can't find application"
```bash
# Reinstalar dependencias de JavaScript
yarn install
```

### Los estilos de Tailwind no se aplican
```bash
# Reconstruir CSS
rails tailwindcss:build

# O reiniciar bin/dev
```

## Próximos Pasos

¡Felicidades! Tu proyecto Rails está configurado y funcionando.

**Siguiente:** [02 - CRUD Manual](02-manual-crud.md) - Aprenderás a crear un CRUD completo paso a paso.

## Recursos

- [Rails Guides - Getting Started](https://guides.rubyonrails.org/getting_started.html)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [Tailwind CSS Documentation](https://tailwindcss.com/docs)

---

**Comandos Resumen:**
```bash
# Crear proyecto
rails new biblioteca -d postgresql --css tailwind
cd biblioteca

# Configurar y crear base de datos
rails db:create

# Crear página de inicio
rails generate controller Pages home

# Iniciar servidor
bin/dev
```
