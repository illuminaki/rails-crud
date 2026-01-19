# Referencia Rápida de Comandos Rails

Esta es una guía de referencia rápida con los comandos más comunes de Rails 7.2.

## Creación de Proyecto

```bash
# Nuevo proyecto con PostgreSQL y Tailwind
rails new nombre_app -d postgresql --css tailwind

# Nuevo proyecto API-only
rails new nombre_app --api -d postgresql

# Entrar al directorio
cd nombre_app
```

## Base de Datos

```bash
# Crear base de datos
rails db:create

# Ejecutar migraciones
rails db:migrate

# Revertir última migración
rails db:rollback

# Revertir N migraciones
rails db:rollback STEP=3

# Resetear base de datos (¡CUIDADO!)
rails db:reset

# Poblar con datos de prueba
rails db:seed

# Ver estado de migraciones
rails db:migrate:status
```

## Generadores

### Modelos

```bash
# Generar modelo
rails generate model User name:string email:string

# Generar modelo con relaciones
rails generate model Post title:string user:references

# Destruir modelo
rails destroy model User
```

### Controladores

```bash
# Generar controlador con acciones
rails generate controller Users index show

# Generar controlador vacío
rails generate controller Users

# Destruir controlador
rails destroy controller Users
```

### Scaffold

```bash
# Generar scaffold completo
rails generate scaffold Product name:string price:decimal

# Destruir scaffold
rails destroy scaffold Product
```

### Migraciones

```bash
# Añadir columna
rails generate migration AddAgeToUsers age:integer

# Eliminar columna
rails generate migration RemoveAgeFromUsers age:integer

# Añadir índice
rails generate migration AddIndexToUsersEmail

# Añadir referencia (foreign key)
rails generate migration AddUserToProducts user:references
```

## Devise

```bash
# Instalar Devise
rails generate devise:install

# Generar modelo User con Devise
rails generate devise User

# Generar vistas de Devise
rails generate devise:views

# Añadir campo a Devise
rails generate migration AddNameToUsers name:string
```

## Mailers

```bash
# Generar mailer
rails generate mailer UserMailer welcome

# Destruir mailer
rails destroy mailer UserMailer
```

## Rutas

```bash
# Ver todas las rutas
rails routes

# Buscar rutas específicas
rails routes | grep users

# Ver rutas de un controlador
rails routes -c users

# Ver rutas en formato expandido
rails routes --expanded
```

## Servidor

```bash
# Iniciar servidor (puerto 3000)
rails server
# o
rails s

# Iniciar en puerto específico
rails server -p 3001

# Iniciar con bin/dev (Rails 7+)
bin/dev

# Iniciar en modo producción
rails server -e production
```

## Consola

```bash
# Abrir consola de Rails
rails console
# o
rails c

# Consola en modo sandbox (cambios no se guardan)
rails console --sandbox

# Consola en producción
rails console -e production
```

### Comandos útiles en consola

```ruby
# Recargar consola
reload!

# Ver todos los usuarios
User.all

# Crear usuario
User.create(name: "Juan", email: "juan@example.com")

# Buscar por ID
User.find(1)

# Buscar por atributo
User.find_by(email: "juan@example.com")

# Actualizar
user = User.first
user.update(name: "Juan Pérez")

# Eliminar
user.destroy

# Contar registros
User.count

# Último registro
User.last

# Primeros 5 registros
User.limit(5)
```

## Assets

```bash
# Precompilar assets
rails assets:precompile

# Limpiar assets compilados
rails assets:clobber

# Compilar Tailwind CSS
rails tailwindcss:build

# Watch Tailwind CSS
rails tailwindcss:watch
```

## Limpieza

```bash
# Limpiar archivos temporales
rails tmp:clear

# Limpiar logs
rails log:clear

# Limpiar cache
rails tmp:cache:clear
```

## Información

```bash
# Ver versión de Rails
rails -v

# Ver información del proyecto
rails about

# Ver estadísticas del código
rails stats
```

## Bundler

```bash
# Instalar gemas
bundle install

# Actualizar gemas
bundle update

# Añadir gema
bundle add nombre_gema

# Añadir gema en grupo específico
bundle add rspec-rails --group development,test

# Ver gemas instaladas
bundle list
```

## Testing

```bash
# Ejecutar todos los tests
rails test

# Ejecutar tests de un archivo
rails test test/models/user_test.rb

# Ejecutar test específico
rails test test/models/user_test.rb:10

# Ejecutar tests del sistema
rails test:system
```

## Anotaciones

```bash
# Anotar modelos con esquema
annotate

# Anotar rutas
annotate --routes
```

## Debugging

```bash
# Ver logs en tiempo real
tail -f log/development.log

# Limpiar logs
> log/development.log
```

## Producción

```bash
# Crear secret key
rails secret

# Ejecutar en producción
RAILS_ENV=production rails db:migrate
RAILS_ENV=production rails assets:precompile
RAILS_ENV=production rails server
```

## Tipos de Datos para Migraciones

| Tipo | Descripción | Ejemplo |
|------|-------------|---------|
| `string` | Texto corto (255 chars) | `name:string` |
| `text` | Texto largo | `description:text` |
| `integer` | Número entero | `age:integer` |
| `decimal` | Número decimal | `price:decimal{8,2}` |
| `float` | Número flotante | `rating:float` |
| `boolean` | Verdadero/Falso | `active:boolean` |
| `date` | Fecha | `birth_date:date` |
| `datetime` | Fecha y hora | `published_at:datetime` |
| `time` | Hora | `start_time:time` |
| `binary` | Datos binarios | `image:binary` |
| `references` | Foreign key | `user:references` |

## Relaciones en Modelos

```ruby
# One-to-Many
class User < ApplicationRecord
  has_many :posts
end

class Post < ApplicationRecord
  belongs_to :user
end

# Many-to-Many
class Student < ApplicationRecord
  has_and_belongs_to_many :courses
end

class Course < ApplicationRecord
  has_and_belongs_to_many :students
end

# One-to-One
class User < ApplicationRecord
  has_one :profile
end

class Profile < ApplicationRecord
  belongs_to :user
end
```

## Validaciones Comunes

```ruby
# Presencia
validates :name, presence: true

# Unicidad
validates :email, uniqueness: true

# Formato
validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }

# Longitud
validates :password, length: { minimum: 6 }

# Rango numérico
validates :age, numericality: { greater_than: 0, less_than: 120 }

# Inclusión
validates :status, inclusion: { in: %w[active inactive] }

# Confirmación
validates :password, confirmation: true

# Personalizada
validate :custom_validation

def custom_validation
  errors.add(:base, "Error personalizado") if some_condition
end
```

## Scopes Útiles

```ruby
# Ordenar
scope :ordered, -> { order(created_at: :desc) }

# Filtrar por estado
scope :active, -> { where(active: true) }

# Recientes
scope :recent, -> { where('created_at > ?', 1.week.ago) }

# Con joins
scope :with_posts, -> { joins(:posts).distinct }
```

## Recursos Adicionales

- [Rails Guides](https://guides.rubyonrails.org/)
- [Rails API](https://api.rubyonrails.org/)
- [Ruby Docs](https://ruby-doc.org/)
- [Devise Wiki](https://github.com/heartcombo/devise/wiki)

## Documentos de Este Tutorial

| Documento | Tema |
|-----------|------|
| [01-project-setup](01-project-setup.md) | Configuración inicial del proyecto |
| [02-manual-crud](02-manual-crud.md) | CRUD manual paso a paso |
| [03-scaffold-crud](03-scaffold-crud.md) | CRUD con scaffold |
| [04-devise-authentication](04-devise-authentication.md) | Autenticación con Devise |
| [05-model-relationships](05-model-relationships.md) | Relaciones entre modelos |
| [06-email-configuration](06-email-configuration.md) | Configuración de emails |
| [07-complete-example](07-complete-example.md) | Ejemplo completo |
| [08-validations-deep-dive](08-validations-deep-dive.md) | Validaciones en profundidad |
| [09-controllers-routes](09-controllers-routes.md) | Controladores y rutas |
| [10-rails-essentials](10-rails-essentials.md) | Temas esenciales de Rails |

---

**Tip:** Guarda esta guía como referencia rápida mientras desarrollas en Rails.
