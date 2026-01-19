# 07 - Ejemplo Completo: Sistema de Biblioteca

## Objetivo Final

Vamos a integrar todo lo aprendido en una aplicación completa que incluye:

**Autenticación** - Login con Devise  
**CRUD Manual** - Libros creados paso a paso  
**CRUD Scaffold** - Autores generados automáticamente  
**Relaciones** - Users ↔ Books ↔ Authors  
**Emails** - Confirmación y notificaciones  
**Autorización** - Solo el dueño puede editar  
**UI Moderna** - Tailwind CSS  

## Resumen de la Arquitectura

```
┌─────────────────────────────────────────────────────────────┐
│                      SISTEMA BIBLIOTECA                      │
└─────────────────────────────────────────────────────────────┘

┌──────────────┐         ┌──────────────┐         ┌──────────────┐
│     USER     │         │     BOOK     │         │    AUTHOR    │
├──────────────┤         ├──────────────┤         ├──────────────┤
│ email        │◄───────┤│ user_id      │         │ name         │
│ password     │         │ author_id    │├───────►│ bio          │
│ confirmed_at │         │ title        │         │ birth_date   │
└──────────────┘         │ isbn         │         │ nationality  │
                         │ pages        │         │ email        │
                         │ description  │         │ website      │
                         └──────────────┘         └──────────────┘

Relaciones:
- User has_many Books
- Author has_many Books
- Book belongs_to User
- Book belongs_to Author
```

## Guía Paso a Paso Completa

### Fase 1: Inicialización del Proyecto

```bash
# 1. Crear el proyecto
rails new biblioteca -d postgresql --css tailwind
cd biblioteca

# 2. Configurar base de datos
# Editar config/database.yml con tus credenciales de PostgreSQL

# 3. Crear las bases de datos
rails db:create

# 4. Iniciar servidor para verificar
bin/dev
# Visita http://localhost:3000
```

### Fase 2: Configuración Inicial

#### 2.1 Añadir Gemas Útiles

Edita `Gemfile`:

```ruby
# Gemfile

source "https://rubygems.org"

ruby "3.2.0"  # o tu versión de Ruby

gem "rails", "~> 7.2.0"
gem "sprockets-rails"
gem "pg", "~> 1.1"
gem "puma", ">= 5.0"
gem "importmap-rails"
gem "turbo-rails"
gem "stimulus-rails"
gem "tailwindcss-rails"
gem "jbuilder"
gem "tzinfo-data", platforms: %i[ windows jruby ]
gem "bootsnap", require: false

# Autenticación
gem "devise"

group :development, :test do
  gem "debug", platforms: %i[ mri windows ]
  gem "better_errors"
  gem "binding_of_caller"
end

group :development do
  gem "web-console"
  gem "letter_opener"
  gem "annotate"
end

group :test do
  gem "capybara"
  gem "selenium-webdriver"
end
```

```bash
bundle install
```

#### 2.2 Crear Página de Inicio

```bash
rails generate controller Pages home
```

Edita `config/routes.rb`:

```ruby
Rails.application.routes.draw do
  root "pages#home"
  get "pages/home"
end
```

Edita `app/views/pages/home.html.erb`:

```erb
<div class="min-h-screen bg-gradient-to-br from-blue-500 via-purple-500 to-pink-500 flex items-center justify-center">
  <div class="bg-white rounded-2xl shadow-2xl p-12 max-w-2xl text-center">
    <h1 class="text-5xl font-bold text-gray-800 mb-4">
      Biblioteca Digital
    </h1>
    <p class="text-xl text-gray-600 mb-8">
      Tu plataforma para descubrir, compartir y gestionar libros
    </p>
    
    <div class="grid grid-cols-1 md:grid-cols-3 gap-4 mb-8">
      <div class="bg-blue-50 p-4 rounded-lg">
        <div class="text-3xl mb-2"></div>
        <h3 class="font-semibold text-gray-800">Descubre</h3>
        <p class="text-sm text-gray-600">Miles de libros</p>
      </div>
      <div class="bg-purple-50 p-4 rounded-lg">
        <div class="text-3xl mb-2"></div>
        <h3 class="font-semibold text-gray-800">Comparte</h3>
        <p class="text-sm text-gray-600">Tus favoritos</p>
      </div>
      <div class="bg-pink-50 p-4 rounded-lg">
        <div class="text-3xl mb-2"></div>
        <h3 class="font-semibold text-gray-800">Conecta</h3>
        <p class="text-sm text-gray-600">Con lectores</p>
      </div>
    </div>
    
    <div class="space-x-4">
      <% if user_signed_in? %>
        <%= link_to "Explorar Libros", books_path, class: "bg-blue-600 hover:bg-blue-700 text-white font-bold py-3 px-6 rounded-lg inline-block" %>
      <% else %>
        <%= link_to "Registrarse", new_user_registration_path, class: "bg-blue-600 hover:bg-blue-700 text-white font-bold py-3 px-6 rounded-lg inline-block" %>
        <%= link_to "Iniciar Sesión", new_user_session_path, class: "bg-gray-600 hover:bg-gray-700 text-white font-bold py-3 px-6 rounded-lg inline-block" %>
      <% end %>
    </div>
  </div>
</div>
```

### Fase 3: Implementar Autenticación (Devise)

```bash
# Instalar Devise
rails generate devise:install
rails generate devise User
rails db:migrate

# Generar vistas
rails generate devise:views
```

Edita `app/models/user.rb` para añadir confirmable:

```ruby
class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :confirmable
  
  has_many :books, dependent: :destroy
  
  validates :email, presence: true, uniqueness: true
  
  after_commit :send_welcome_email, on: :create
  
  private
  
  def send_welcome_email
    NotificationsMailer.welcome(self).deliver_later if confirmed?
  end
end
```

Configura Action Mailer en `config/environments/development.rb`:

```ruby
config.action_mailer.delivery_method = :letter_opener
config.action_mailer.perform_deliveries = true
config.action_mailer.default_url_options = { host: 'localhost', port: 3000 }
```

### Fase 4: Crear Modelo Author (Scaffold)

```bash
rails generate scaffold Author name:string bio:text birth_date:date nationality:string email:string website:string
rails db:migrate
```

Edita `app/models/author.rb`:

```ruby
class Author < ApplicationRecord
  has_many :books, dependent: :destroy
  
  validates :name, presence: true, length: { minimum: 2, maximum: 100 }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :website, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]) }, allow_blank: true
  
  scope :ordered_by_name, -> { order(name: :asc) }
  
  def age
    return nil unless birth_date
    ((Time.zone.now - birth_date.to_time) / 1.year.seconds).floor
  end
  
  def books_count
    books.count
  end
end
```

### Fase 5: Crear Modelo Book (Manual)

```bash
rails generate model Book title:string isbn:string pages:integer published_date:date description:text
rails generate migration AddUserToBooks user:references
rails generate migration AddAuthorToBooks author:references
rails db:migrate
```

Edita `app/models/book.rb`:

```ruby
class Book < ApplicationRecord
  belongs_to :user
  belongs_to :author, optional: true
  
  validates :title, presence: true, length: { minimum: 1, maximum: 200 }
  validates :isbn, uniqueness: true, allow_blank: true
  validates :pages, numericality: { greater_than: 0 }, allow_nil: true
  
  scope :ordered_by_title, -> { order(title: :asc) }
  scope :recent, -> { order(created_at: :desc) }
  
  def full_info
    info = title
    info += " por #{author.name}" if author
    info
  end
end
```

Crea el controlador:

```bash
rails generate controller Books --skip-template-engine
```

Edita `app/controllers/books_controller.rb`:

```ruby
class BooksController < ApplicationController
  before_action :authenticate_user!, except: [:index, :show]
  before_action :set_book, only: [:show, :edit, :update, :destroy]
  before_action :authorize_user!, only: [:edit, :update, :destroy]
  
  def index
    @books = Book.includes(:user, :author).ordered_by_title
  end
  
  def show
  end
  
  def new
    @book = current_user.books.build
  end
  
  def create
    @book = current_user.books.build(book_params)
    
    if @book.save
      redirect_to @book, notice: 'Libro creado exitosamente.'
    else
      render :new, status: :unprocessable_entity
    end
  end
  
  def edit
  end
  
  def update
    if @book.update(book_params)
      redirect_to @book, notice: 'Libro actualizado exitosamente.'
    else
      render :edit, status: :unprocessable_entity
    end
  end
  
  def destroy
    @book.destroy
    redirect_to books_url, notice: 'Libro eliminado exitosamente.'
  end
  
  private
  
  def set_book
    @book = Book.find(params[:id])
  end
  
  def authorize_user!
    unless @book.user == current_user
      redirect_to books_path, alert: 'No tienes permiso para realizar esta acción.'
    end
  end
  
  def book_params
    params.require(:book).permit(:title, :author_id, :isbn, :pages, :published_date, :description)
  end
end
```

Actualiza `config/routes.rb`:

```ruby
Rails.application.routes.draw do
  devise_for :users
  
  resources :authors
  resources :books
  
  root "pages#home"
end
```

### Fase 6: Crear Mailer de Notificaciones

```bash
rails generate mailer Notifications welcome
```

Edita `app/mailers/notifications_mailer.rb`:

```ruby
class NotificationsMailer < ApplicationMailer
  default from: 'noreply@biblioteca.com'
  
  def welcome(user)
    @user = user
    mail(to: @user.email, subject: '¡Bienvenido a Biblioteca!')
  end
end
```

### Fase 7: Crear las Vistas

Crea todas las vistas siguiendo los ejemplos de las guías anteriores:

```
app/views/
├── layouts/
│   └── application.html.erb      # Navbar y layout
├── pages/
│   └── home.html.erb              # Página de inicio
├── books/
│   ├── index.html.erb             # Lista de libros
│   ├── show.html.erb              # Detalle de libro
│   ├── new.html.erb               # Formulario nuevo
│   ├── edit.html.erb              # Formulario editar
│   └── _form.html.erb             # Partial del formulario
├── authors/
│   ├── index.html.erb             # Lista de autores
│   ├── show.html.erb              # Detalle de autor
│   ├── new.html.erb               # Formulario nuevo
│   ├── edit.html.erb              # Formulario editar
│   └── _form.html.erb             # Partial del formulario
└── devise/
    ├── sessions/new.html.erb      # Login
    ├── registrations/new.html.erb # Registro
    └── passwords/new.html.erb     # Recuperar contraseña
```

### Fase 8: Poblar la Base de Datos

Edita `db/seeds.rb`:

```ruby
# db/seeds.rb

puts "Limpiando base de datos..."
Book.destroy_all
Author.destroy_all
User.destroy_all

puts "Creando usuarios..."
user1 = User.create!(
  email: 'admin@biblioteca.com',
  password: 'password123',
  password_confirmation: 'password123',
  confirmed_at: Time.current
)

user2 = User.create!(
  email: 'usuario@biblioteca.com',
  password: 'password123',
  password_confirmation: 'password123',
  confirmed_at: Time.current
)

puts "Creando autores..."
garcia_marquez = Author.create!(
  name: 'Gabriel García Márquez',
  bio: 'Escritor, novelista, cuentista, guionista, editor y periodista colombiano. Premio Nobel de Literatura en 1982.',
  birth_date: Date.new(1927, 3, 6),
  nationality: 'Colombiano',
  email: 'ggm@example.com',
  website: 'https://www.gabrielgarciamarquez.com'
)

borges = Author.create!(
  name: 'Jorge Luis Borges',
  bio: 'Escritor argentino, uno de los autores más destacados de la literatura del siglo XX.',
  birth_date: Date.new(1899, 8, 24),
  nationality: 'Argentino'
)

cortazar = Author.create!(
  name: 'Julio Cortázar',
  bio: 'Escritor, traductor e intelectual argentino. Uno de los autores más innovadores de su tiempo.',
  birth_date: Date.new(1914, 8, 26),
  nationality: 'Argentino'
)

allende = Author.create!(
  name: 'Isabel Allende',
  bio: 'Escritora chilena, autora de la novela La casa de los espíritus.',
  birth_date: Date.new(1942, 8, 2),
  nationality: 'Chilena',
  website: 'https://www.isabelallende.com'
)

puts "Creando libros..."

Book.create!(
  title: 'Cien años de soledad',
  author: garcia_marquez,
  user: user1,
  isbn: '978-0307474728',
  pages: 417,
  published_date: Date.new(1967, 5, 30),
  description: 'La obra maestra de Gabriel García Márquez narra la historia de la familia Buendía a lo largo de siete generaciones en el pueblo ficticio de Macondo.'
)

Book.create!(
  title: 'El amor en los tiempos del cólera',
  author: garcia_marquez,
  user: user1,
  isbn: '978-0307389732',
  pages: 368,
  published_date: Date.new(1985, 1, 1),
  description: 'Una historia de amor que transcurre a lo largo de más de cincuenta años.'
)

Book.create!(
  title: 'Ficciones',
  author: borges,
  user: user2,
  isbn: '978-0802130303',
  pages: 174,
  published_date: Date.new(1944, 1, 1),
  description: 'Colección de cuentos que exploran temas filosóficos y metafísicos.'
)

Book.create!(
  title: 'El Aleph',
  author: borges,
  user: user2,
  isbn: '978-8420633145',
  pages: 203,
  published_date: Date.new(1949, 1, 1),
  description: 'Colección de cuentos cortos que incluye algunos de los relatos más famosos de Borges.'
)

Book.create!(
  title: 'Rayuela',
  author: cortazar,
  user: user1,
  isbn: '978-8420633114',
  pages: 600,
  published_date: Date.new(1963, 1, 1),
  description: 'Novela experimental que puede leerse de múltiples formas.'
)

Book.create!(
  title: 'La casa de los espíritus',
  author: allende,
  user: user2,
  isbn: '978-0525433446',
  pages: 448,
  published_date: Date.new(1982, 1, 1),
  description: 'Saga familiar que abarca cuatro generaciones en Chile.'
)

puts "¡Datos creados exitosamente!"
puts "Resumen:"
puts "   - #{User.count} usuarios"
puts "   - #{Author.count} autores"
puts "   - #{Book.count} libros"
puts ""
puts "Credenciales de prueba:"
puts "   Email: admin@biblioteca.com"
puts "   Password: password123"
```

Ejecuta:

```bash
rails db:seed
```

## Layout Final con Navbar

Edita `app/views/layouts/application.html.erb`:

```erb
<!DOCTYPE html>
<html>
  <head>
    <title>Biblioteca Digital</title>
    <meta name="viewport" content="width=device-width,initial-scale=1">
    <%= csrf_meta_tags %>
    <%= csp_meta_tag %>
    <%= stylesheet_link_tag "tailwind", "inter-font", "data-turbo-track": "reload" %>
    <%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>
    <%= javascript_importmap_tags %>
  </head>

  <body class="bg-gray-50">
    <!-- Navbar -->
    <nav class="bg-white shadow-lg sticky top-0 z-50">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div class="flex justify-between h-16">
          <div class="flex items-center space-x-8">
            <%= link_to root_path, class: "flex items-center" do %>
              <span class="text-2xl font-bold bg-gradient-to-r from-blue-600 to-purple-600 bg-clip-text text-transparent">
                Biblioteca
              </span>
            <% end %>
            
            <div class="hidden md:flex items-center space-x-4">
              <%= link_to "Libros", books_path, class: "text-gray-700 hover:text-blue-600 px-3 py-2 rounded-md transition" %>
              <%= link_to "Autores", authors_path, class: "text-gray-700 hover:text-blue-600 px-3 py-2 rounded-md transition" %>
            </div>
          </div>
          
          <div class="flex items-center space-x-4">
            <% if user_signed_in? %>
              <span class="text-gray-700 hidden md:block">
                <%= current_user.email %>
              </span>
              <%= button_to "Cerrar Sesión", destroy_user_session_path, method: :delete, 
                  class: "bg-red-500 hover:bg-red-600 text-white px-4 py-2 rounded-md transition" %>
            <% else %>
              <%= link_to "Iniciar Sesión", new_user_session_path, 
                  class: "text-gray-700 hover:text-blue-600 px-3 py-2 rounded-md transition" %>
              <%= link_to "Registrarse", new_user_registration_path, 
                  class: "bg-blue-600 hover:bg-blue-700 text-white px-4 py-2 rounded-md transition" %>
            <% end %>
          </div>
        </div>
      </div>
    </nav>
    
    <!-- Flash messages -->
    <% if notice %>
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 mt-4">
        <div class="bg-green-100 border-l-4 border-green-500 text-green-700 p-4 rounded animate-fade-in">
          <%= notice %>
        </div>
      </div>
    <% end %>
    
    <% if alert %>
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 mt-4">
        <div class="bg-red-100 border-l-4 border-red-500 text-red-700 p-4 rounded animate-fade-in">
          <%= alert %>
        </div>
      </div>
    <% end %>
    
    <!-- Main content -->
    <main class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      <%= yield %>
    </main>
    
    <!-- Footer -->
    <footer class="bg-white border-t border-gray-200 mt-12">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        <div class="text-center text-gray-600">
          <p>© <%= Time.current.year %> Biblioteca Digital. Hecho con Rails 7.2</p>
          <p class="text-sm mt-2">
            <%= link_to "Inicio", root_path, class: "hover:text-blue-600" %> •
            <%= link_to "Libros", books_path, class: "hover:text-blue-600" %> •
            <%= link_to "Autores", authors_path, class: "hover:text-blue-600" %>
          </p>
        </div>
      </div>
    </footer>
  </body>
</html>
```

## Checklist Final

### Configuración
- [ ] Proyecto Rails 7.2 creado
- [ ] PostgreSQL configurado
- [ ] Tailwind CSS funcionando
- [ ] Gemas instaladas

### Autenticación
- [ ] Devise instalado
- [ ] Usuarios pueden registrarse
- [ ] Confirmación de email funciona
- [ ] Login/Logout funciona

### Modelos
- [ ] User creado con Devise
- [ ] Author creado con scaffold
- [ ] Book creado manualmente
- [ ] Relaciones configuradas

### Funcionalidad
- [ ] CRUD de libros completo
- [ ] CRUD de autores completo
- [ ] Solo el dueño puede editar sus libros
- [ ] Emails se envían correctamente

### UI/UX
- [ ] Navbar responsive
- [ ] Flash messages funcionan
- [ ] Vistas con Tailwind CSS
- [ ] Página de inicio atractiva

## Comandos para Ejecutar Todo

```bash
# 1. Crear proyecto
rails new biblioteca -d postgresql --css tailwind
cd biblioteca

# 2. Añadir gemas al Gemfile y ejecutar
bundle install

# 3. Configurar base de datos
rails db:create

# 4. Instalar Devise
rails generate devise:install
rails generate devise User
rails generate devise:views

# 5. Crear modelos
rails generate scaffold Author name:string bio:text birth_date:date nationality:string email:string website:string
rails generate model Book title:string isbn:string pages:integer published_date:date description:text
rails generate migration AddUserToBooks user:references
rails generate migration AddAuthorToBooks author:references

# 6. Crear controladores
rails generate controller Pages home
rails generate controller Books --skip-template-engine

# 7. Crear mailer
rails generate mailer Notifications welcome

# 8. Migrar
rails db:migrate

# 9. Poblar datos
rails db:seed

# 10. Iniciar servidor
bin/dev
```

## Próximos Pasos (Mejoras Opcionales)

### 1. Búsqueda
```bash
gem 'ransack'  # Búsqueda avanzada
gem 'pg_search'  # Búsqueda full-text
```

### 2. Paginación
```bash
gem 'kaminari'  # Paginación
gem 'pagy'  # Alternativa más rápida
```

### 3. Imágenes
```bash
gem 'active_storage'  # Subir imágenes de portadas
gem 'image_processing'  # Redimensionar imágenes
```

### 4. Testing
```bash
gem 'rspec-rails'  # Tests
gem 'factory_bot_rails'  # Factories
gem 'faker'  # Datos falsos
```

### 5. Autorización Avanzada
```bash
gem 'pundit'  # Políticas de autorización
gem 'cancancan'  # Alternativa
```

## Recursos Adicionales

- [Rails Guides](https://guides.rubyonrails.org/)
- [Devise Documentation](https://github.com/heartcombo/devise)
- [Tailwind CSS](https://tailwindcss.com/)
- [PostgreSQL Docs](https://www.postgresql.org/docs/)

## ¡Felicidades!

Has completado el tutorial completo de Rails 7.2. Ahora sabes:

Crear proyectos Rails desde cero  
Implementar autenticación con Devise  
Crear CRUDs manualmente y con scaffold  
Establecer relaciones entre modelos  
Configurar envío de emails  
Diseñar interfaces con Tailwind CSS  
Proteger rutas y autorizar acciones  

**¡Estás listo para crear tus propias aplicaciones Rails!**

---

**Comandos Resumen Completo:**
```bash
# Setup completo
rails new biblioteca -d postgresql --css tailwind
cd biblioteca
bundle install
rails db:create
rails generate devise:install
rails generate devise User
rails generate scaffold Author name:string bio:text birth_date:date nationality:string email:string website:string
rails generate model Book title:string isbn:string pages:integer published_date:date description:text
rails generate migration AddUserToBooks user:references
rails generate migration AddAuthorToBooks author:references
rails generate controller Pages home
rails generate controller Books
rails generate mailer Notifications welcome
rails db:migrate
rails db:seed
bin/dev
```
