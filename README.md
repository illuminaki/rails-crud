# Rails CRUD Tutorial

Tutorial completo para aprender Ruby on Rails 8 desde cero. Este repositorio contiene tanto documentación teórica como una aplicación funcional de ejemplo.

## Aplicación de Ejemplo

Esta aplicación incluye:

- **Rails 8.0.4** con PostgreSQL
- **Tailwind CSS** para estilos modernos
- **Devise** con confirmación por email
- **Letter Opener** para ver emails en desarrollo
- **CRUD con Scaffold** (modelo Book)

### Inicio Rápido

```bash
# 1. Clonar el repositorio
git clone <url-del-repo>
cd rails-crud

# 2. Instalar dependencias
bundle install

# 3. Iniciar PostgreSQL con Docker
docker compose up -d

# 4. Crear y migrar la base de datos
rails db:create db:migrate

# 5. Iniciar el servidor
bin/dev
```

La aplicación estará disponible en: **http://localhost:3000**

### URLs Disponibles

| URL | Descripción |
|-----|-------------|
| `/` | Página de inicio |
| `/books` | CRUD de libros |
| `/users/sign_up` | Registro de usuarios |
| `/users/sign_in` | Inicio de sesión |

### Características

- Registro con confirmación de email (**Letter Opener** abre el email automáticamente)
- Autenticación JWT-ready con Devise
- Diseño responsive con Tailwind CSS
- CRUD completo generado con Scaffold

## Documentación

El directorio `docs/` contiene tutoriales paso a paso:

### Fundamentos

| # | Tema | Descripción |
|---|------|-------------|
| 01 | [Configuración del Proyecto](docs/01-project-setup.md) | Crear proyecto Rails con PostgreSQL y Tailwind |
| 02 | [CRUD Manual](docs/02-manual-crud.md) | Crear CRUD sin scaffold, entendiendo cada parte |
| 03 | [CRUD con Scaffold](docs/03-scaffold-crud.md) | Generar CRUD automáticamente |
| 04 | [Autenticación con Devise](docs/04-devise-authentication.md) | Sistema completo de usuarios |
| 05 | [Relaciones entre Modelos](docs/05-model-relationships.md) | has_many, belongs_to, etc. |
| 06 | [Configuración de Emails](docs/06-email-configuration.md) | Action Mailer y Letter Opener |
| 07 | [Ejemplo Completo](docs/07-complete-example.md) | Aplicación integrada |

### Temas Avanzados

| # | Tema | Descripción |
|---|------|-------------|
| 08 | [Validaciones en Profundidad](docs/08-validations-deep-dive.md) | Validaciones básicas, custom y mejores prácticas |
| 09 | [Controladores y Rutas](docs/09-controllers-routes.md) | Callbacks, params, respuestas, routing avanzado |
| 10 | [Temas Esenciales](docs/10-rails-essentials.md) | Scopes, callbacks, servicios, jobs, i18n, seguridad |

### Referencias

- [Referencia Rápida](docs/QUICK-REFERENCE.md) - Comandos más comunes

## Stack Tecnológico

- **Ruby** 3.2+
- **Rails** 8.0+
- **PostgreSQL** 16 (via Docker)
- **Tailwind CSS** 4.x
- **Devise** (autenticación)
- **Letter Opener** (emails en desarrollo)

## Estructura del Proyecto

```
rails-crud/
├── app/
│   ├── controllers/      # Controladores
│   ├── models/           # Modelos (User, Book)
│   ├── views/            # Vistas ERB
│   └── helpers/          # Helpers de vista
├── config/
│   ├── routes.rb         # Rutas de la aplicación
│   └── database.yml      # Configuración de BD
├── db/
│   ├── migrate/          # Migraciones
│   └── schema.rb         # Esquema actual
├── docs/                 # Documentación del tutorial
├── docker-compose.yml    # PostgreSQL en Docker
└── Gemfile               # Dependencias Ruby
```

## Requisitos

- Ruby 3.2 o superior
- Node.js 18+
- Docker (para PostgreSQL)
- Git

## Verificar Instalación

```bash
ruby -v      # >= 3.2
rails -v     # >= 8.0
node -v      # >= 18
docker -v    # Cualquier versión reciente
```

## Contribuir

1. Fork el proyecto
2. Crea una rama (`git checkout -b feature/nueva-funcionalidad`)
3. Commit tus cambios (`git commit -am 'Añade nueva funcionalidad'`)
4. Push a la rama (`git push origin feature/nueva-funcionalidad`)
5. Abre un Pull Request

## Licencia

Este proyecto está bajo la licencia MIT. Ver [LICENSE](LICENSE) para más detalles.

---

Hecho con Ruby on Rails
