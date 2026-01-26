# 05 - Relaciones entre Modelos

## ¿Qué vamos a hacer?

Vamos a crear relaciones entre nuestros modelos para conectar:
- **Users** con **Books** (un usuario tiene muchos libros)
- **Authors** con **Books** (un autor tiene muchos libros)
- **Books** pertenecen a **User** y **Author**

## Tipos de Relaciones en Rails

### 1. One-to-Many (Uno a Muchos)
```
Author ──has_many──> Books
Book ──belongs_to──> Author
```
Un autor tiene muchos libros, un libro pertenece a un autor.

### 2. Many-to-Many (Muchos a Muchos)
```
Books <──has_and_belongs_to_many──> Categories
```
Un libro puede tener muchas categorías, una categoría puede tener muchos libros.

### 3. One-to-One (Uno a Uno)
```
User ──has_one──> Profile
Profile ──belongs_to──> User
```
Un usuario tiene un perfil, un perfil pertenece a un usuario.

## Relaciones que Implementaremos

```
User
  └── has_many :books

Author
  └── has_many :books

Book
  ├── belongs_to :user
  └── belongs_to :author
```

## Paso a Paso: Implementar Relaciones

### Paso 1: Añadir Relación User → Books

#### 1.1 Crear Migración

```bash
# Añadir columna user_id a books
rails generate migration AddUserToBooks user:references
```

**¿Qué hace `user:references`?**
- Crea una columna `user_id` en la tabla `books`
- Añade un índice para mejorar rendimiento
- Añade una foreign key constraint (integridad referencial)

Revisa la migración `db/migrate/XXXXXX_add_user_to_books.rb`:

```ruby
class AddUserToBooks < ActiveRecord::Migration[7.2]
  def change
    add_reference :books, :user, null: false, foreign_key: true
  end
end
```

**Parámetros explicados:**
- `add_reference :books, :user` - Añade `user_id` a `books`
- `null: false` - El campo no puede estar vacío (cada libro debe tener un usuario)
- `foreign_key: true` - Crea constraint de clave foránea

**Si quieres que sea opcional (puede ser nil):**
```ruby
add_reference :books, :user, null: true, foreign_key: true
```

#### 1.2 Ejecutar Migración

```bash
rails db:migrate
```

**Error Común:**
Si ya tienes libros en la base de datos, obtendrás un error porque `null: false` requiere que todos los libros tengan un `user_id`.

**Solución:**
```bash
# Revertir la migración
rails db:rollback

# Editar la migración para permitir null temporalmente
# O eliminar los libros existentes
rails console
Book.destroy_all
exit

# Volver a ejecutar
rails db:migrate
```

#### 1.3 Actualizar el Modelo User

Edita `app/models/user.rb`:

```ruby
class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :confirmable
  
  # Relaciones
  has_many :books, dependent: :destroy
  
  validates :email, presence: true, uniqueness: true
end
```

**¿Qué hace `dependent: :destroy`?**
- Cuando eliminas un usuario, también elimina todos sus libros
- Otras opciones:
  - `dependent: :nullify` - Pone `user_id` en `nil`
  - `dependent: :restrict_with_error` - No permite eliminar si tiene libros

#### 1.4 Actualizar el Modelo Book

Edita `app/models/book.rb`:

```ruby
class Book < ApplicationRecord
  # Relaciones
  belongs_to :user
  belongs_to :author, optional: true  # Lo haremos obligatorio después
  
  # Validaciones
  validates :title, presence: true, length: { minimum: 1, maximum: 200 }
  validates :author_name, presence: true  # Temporal, usaremos author después
  validates :isbn, uniqueness: true, allow_blank: true
  validates :pages, numericality: { greater_than: 0 }, allow_nil: true
  
  scope :ordered_by_title, -> { order(title: :asc) }
  
  def full_info
    "#{title} por #{author_name}"
  end
end
```

**¿Qué hace `optional: true`?**
- Permite que `author_id` sea `nil`
- Por defecto, `belongs_to` requiere que la asociación exista

### Paso 2: Añadir Relación Author → Books

#### 2.1 Crear Migración

```bash
# Añadir columna author_id a books
rails generate migration AddAuthorToBooks author:references
```

#### 2.2 Ejecutar Migración

```bash
rails db:migrate
```

#### 2.3 Actualizar el Modelo Author

Edita `app/models/author.rb`:

```ruby
class Author < ApplicationRecord
  # Relaciones
  has_many :books, dependent: :destroy
  
  # Validaciones
  validates :name, presence: true, length: { minimum: 2, maximum: 100 }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :website, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]) }, allow_blank: true
  
  scope :ordered_by_name, -> { order(name: :asc) }
  
  def age
    return nil unless birth_date
    ((Time.zone.now - birth_date.to_time) / 1.year.seconds).floor
  end
  
  def full_info
    info = name
    info += " (#{nationality})" if nationality.present?
    info
  end
  
  # Método para contar libros
  def books_count
    books.count
  end
end
```

### Paso 3: Actualizar el Controlador de Books

Ahora que `Book` pertenece a `User`, debemos asignar el usuario actual al crear un libro.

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
    # @book ya está definido por set_book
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
    # @book ya está definido por set_book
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
  
  # Solo el dueño del libro puede editarlo/eliminarlo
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

**Cambios importantes:**

1. **`current_user.books.build`** - Crea un libro asociado al usuario actual
2. **`includes(:user, :author)`** - Eager loading para evitar N+1 queries
3. **`authorize_user!`** - Solo el dueño puede editar/eliminar
4. **`:author_id` en params** - Ahora usamos la relación con Author

### Paso 4: Actualizar las Vistas de Books

#### 4.1 Actualizar el Formulario

Edita `app/views/books/_form.html.erb`:

```erb
<%= form_with(model: book, class: "space-y-6") do |form| %>
  <% if book.errors.any? %>
    <div class="bg-red-100 border-l-4 border-red-500 text-red-700 p-4 rounded">
      <h3 class="font-bold mb-2"><%= pluralize(book.errors.count, "error") %> impidieron guardar este libro:</h3>
      <ul class="list-disc list-inside">
        <% book.errors.full_messages.each do |message| %>
          <li><%= message %></li>
        <% end %>
      </ul>
    </div>
  <% end %>

  <div>
    <%= form.label :title, "Título", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.text_field :title, class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
  </div>

  <div>
    <%= form.label :author_id, "Autor", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.collection_select :author_id, Author.ordered_by_name, :id, :name, 
        { prompt: "Selecciona un autor" }, 
        { class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" } %>
    <p class="mt-1 text-sm text-gray-500">
      ¿No encuentras el autor? <%= link_to "Crear nuevo autor", new_author_path, target: "_blank", class: "text-blue-600 hover:underline" %>
    </p>
  </div>

  <div>
    <%= form.label :isbn, "ISBN", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.text_field :isbn, class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
  </div>

  <div>
    <%= form.label :pages, "Páginas", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.number_field :pages, class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
  </div>

  <div>
    <%= form.label :published_date, "Fecha de publicación", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.date_field :published_date, class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
  </div>

  <div>
    <%= form.label :description, "Descripción", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.text_area :description, rows: 4, class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
  </div>

  <div class="flex space-x-4">
    <%= form.submit "Guardar", class: "bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded cursor-pointer" %>
    <%= link_to "Cancelar", books_path, class: "bg-gray-500 hover:bg-gray-600 text-white font-bold py-2 px-4 rounded" %>
  </div>
<% end %>
```

**¿Qué hace `collection_select`?**
- Crea un `<select>` con opciones de una colección
- `Author.ordered_by_name` - Colección de autores
- `:id` - Valor que se guarda (author_id)
- `:name` - Texto que se muestra
- `prompt:` - Opción por defecto

#### 4.2 Actualizar Vista Show

Edita `app/views/books/show.html.erb`:

```erb
<div class="bg-white rounded-lg shadow-lg p-8">
  <div class="mb-6">
    <%= link_to "← Volver a libros", books_path, class: "text-blue-600 hover:text-blue-800" %>
  </div>
  
  <h1 class="text-4xl font-bold text-gray-900 mb-4">
    <%= @book.title %>
  </h1>
  
  <div class="space-y-4">
    <% if @book.author %>
      <div>
        <span class="font-semibold text-gray-700">Autor:</span>
        <%= link_to @book.author.name, @book.author, class: "text-blue-600 hover:underline" %>
      </div>
    <% end %>
    
    <div>
      <span class="font-semibold text-gray-700">Añadido por:</span>
      <span class="text-gray-900"><%= @book.user.email %></span>
    </div>
    
    <% if @book.isbn.present? %>
      <div>
        <span class="font-semibold text-gray-700">ISBN:</span>
        <span class="text-gray-900"><%= @book.isbn %></span>
      </div>
    <% end %>
    
    <% if @book.pages.present? %>
      <div>
        <span class="font-semibold text-gray-700">Páginas:</span>
        <span class="text-gray-900"><%= @book.pages %></span>
      </div>
    <% end %>
    
    <% if @book.published_date.present? %>
      <div>
        <span class="font-semibold text-gray-700">Fecha de publicación:</span>
        <span class="text-gray-900"><%= @book.published_date.strftime("%d/%m/%Y") %></span>
      </div>
    <% end %>
    
    <% if @book.description.present? %>
      <div>
        <span class="font-semibold text-gray-700">Descripción:</span>
        <p class="text-gray-900 mt-2"><%= simple_format(@book.description) %></p>
      </div>
    <% end %>
    
    <div class="text-sm text-gray-500 mt-6">
      <p>Creado: <%= @book.created_at.strftime("%d/%m/%Y %H:%M") %></p>
      <p>Última actualización: <%= @book.updated_at.strftime("%d/%m/%Y %H:%M") %></p>
    </div>
  </div>
  
  <% if @book.user == current_user %>
    <div class="mt-8 flex space-x-4">
      <%= link_to "Editar", edit_book_path(@book), class: "bg-yellow-500 hover:bg-yellow-600 text-white font-bold py-2 px-4 rounded" %>
      <%= button_to "Eliminar", @book, method: :delete, data: { turbo_confirm: "¿Estás seguro de eliminar este libro?" }, class: "bg-red-500 hover:bg-red-600 text-white font-bold py-2 px-4 rounded" %>
    </div>
  <% end %>
</div>
```

#### 4.3 Actualizar Vista Index

Edita `app/views/books/index.html.erb`:

```erb
<div class="mb-6 flex justify-between items-center">
  <h1 class="text-3xl font-bold text-gray-900">Libros</h1>
  <% if user_signed_in? %>
    <%= link_to "Nuevo Libro", new_book_path, class: "bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded" %>
  <% end %>
</div>

<% if @books.any? %>
  <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
    <% @books.each do |book| %>
      <div class="bg-white rounded-lg shadow-md p-6 hover:shadow-xl transition-shadow">
        <h2 class="text-xl font-bold text-gray-800 mb-2">
          <%= book.title %>
        </h2>
        <% if book.author %>
          <p class="text-gray-600 mb-2">
            <span class="font-semibold">Autor:</span> 
            <%= link_to book.author.name, book.author, class: "text-blue-600 hover:underline" %>
          </p>
        <% end %>
        <p class="text-sm text-gray-500 mb-2">
          Añadido por: <%= book.user.email %>
        </p>
        <% if book.isbn.present? %>
          <p class="text-gray-600 mb-2">
            <span class="font-semibold">ISBN:</span> <%= book.isbn %>
          </p>
        <% end %>
        <% if book.pages.present? %>
          <p class="text-gray-600 mb-4">
            <span class="font-semibold">Páginas:</span> <%= book.pages %>
          </p>
        <% end %>
        <div class="flex space-x-2">
          <%= link_to "Ver", book, class: "bg-blue-500 hover:bg-blue-600 text-white px-3 py-1 rounded text-sm" %>
          <% if user_signed_in? && book.user == current_user %>
            <%= link_to "Editar", edit_book_path(book), class: "bg-yellow-500 hover:bg-yellow-600 text-white px-3 py-1 rounded text-sm" %>
            <%= button_to "Eliminar", book, method: :delete, data: { turbo_confirm: "¿Estás seguro?" }, class: "bg-red-500 hover:bg-red-600 text-white px-3 py-1 rounded text-sm" %>
          <% end %>
        </div>
      </div>
    <% end %>
  </div>
<% else %>
  <div class="bg-yellow-100 border-l-4 border-yellow-500 text-yellow-700 p-4 rounded">
    <p>No hay libros registrados. 
      <% if user_signed_in? %>
        <%= link_to "Crea el primero", new_book_path, class: "underline font-semibold" %>
      <% else %>
        <%= link_to "Inicia sesión", new_user_session_path, class: "underline font-semibold" %> para crear uno.
      <% end %>
    </p>
  </div>
<% end %>
```

### Paso 5: Actualizar Vista de Author

Edita `app/views/authors/show.html.erb` para mostrar los libros del autor:

```erb
<div class="bg-white rounded-lg shadow-lg p-8">
  <div class="mb-6">
    <%= link_to "← Volver a autores", authors_path, class: "text-blue-600 hover:text-blue-800" %>
  </div>
  
  <h1 class="text-4xl font-bold text-gray-900 mb-6">
    <%= @author.name %>
  </h1>
  
  <!-- Información del autor (código existente) -->
  
  <!-- Sección de libros del autor -->
  <div class="mt-8">
    <h2 class="text-2xl font-bold text-gray-900 mb-4">
      Libros de este autor (<%= @author.books_count %>)
    </h2>
    
    <% if @author.books.any? %>
      <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
        <% @author.books.each do |book| %>
          <div class="border border-gray-200 rounded-lg p-4 hover:shadow-md transition-shadow">
            <h3 class="font-bold text-lg text-gray-800">
              <%= link_to book.title, book, class: "text-blue-600 hover:underline" %>
            </h3>
            <% if book.published_date %>
              <p class="text-sm text-gray-600">Publicado: <%= book.published_date.year %></p>
            <% end %>
            <% if book.pages %>
              <p class="text-sm text-gray-600"><%= book.pages %> páginas</p>
            <% end %>
          </div>
        <% end %>
      </div>
    <% else %>
      <p class="text-gray-500 italic">Este autor aún no tiene libros registrados.</p>
    <% end %>
  </div>
  
  <div class="mt-8 flex space-x-4">
    <%= link_to "Editar", edit_author_path(@author), class: "bg-yellow-500 hover:bg-yellow-600 text-white font-bold py-2 px-4 rounded" %>
    <%= button_to "Eliminar", @author, method: :delete, data: { turbo_confirm: "¿Estás seguro de eliminar este autor?" }, class: "bg-red-500 hover:bg-red-600 text-white font-bold py-2 px-4 rounded" %>
  </div>
</div>
```

## 🔍 Consultas con Relaciones

### En la Consola de Rails

```bash
rails console
```

```ruby
# Obtener todos los libros de un usuario
user = User.first
user.books

# Obtener todos los libros de un autor
author = Author.first
author.books

# Obtener el usuario de un libro
book = Book.first
book.user

# Obtener el autor de un libro
book.author

# Crear un libro asociado a un usuario
user.books.create(title: "Nuevo Libro", author: Author.first)

# Contar libros de un autor
author.books.count

# Buscar libros por autor
Book.where(author: author)
Book.joins(:author).where(authors: { name: "Gabriel García Márquez" })
```

## Optimización: N+1 Queries

### Problema N+1

```ruby
# MAL: Genera 1 query para libros + N queries para autores
@books = Book.all
@books.each do |book|
  puts book.author.name  # Query por cada libro
end
```

### Solución: Eager Loading

```ruby
# BIEN: Genera solo 2 queries (libros + autores)
@books = Book.includes(:author, :user)
@books.each do |book|
  puts book.author.name  # No genera query adicional
end
```

**Ya lo implementamos en el controlador:**
```ruby
def index
  @books = Book.includes(:user, :author).ordered_by_title
end
```

## Checklist de Verificación

- [ ] Migración `user_id` en books ejecutada
- [ ] Migración `author_id` en books ejecutada
- [ ] Modelo User tiene `has_many :books`
- [ ] Modelo Author tiene `has_many :books`
- [ ] Modelo Book tiene `belongs_to :user` y `belongs_to :author`
- [ ] Controlador asigna `current_user` al crear libro
- [ ] Formulario tiene selector de autor
- [ ] Vista show muestra autor y usuario
- [ ] Solo el dueño puede editar/eliminar su libro
- [ ] Vista de autor muestra sus libros

## Errores Comunes

### "Validation failed: User must exist"
```ruby
# Asegúrate de estar logueado al crear un libro
# O haz la relación opcional:
belongs_to :user, optional: true
```

### "undefined method `name' for nil:NilClass"
```ruby
# El libro no tiene autor asignado
# Usa safe navigation:
<%= book.author&.name %>
# O verifica:
<% if book.author %>
  <%= book.author.name %>
<% end %>
```

### N+1 Queries
```ruby
# Usa includes en el controlador
@books = Book.includes(:user, :author)
```

## Guía Completa de Tipos de Relaciones

Rails soporta varios tipos de relaciones entre modelos. Aquí explicamos cada una en detalle.

---

### 1. belongs_to - Pertenece a

**Definición:** Un modelo "pertenece a" otro. La tabla del modelo que tiene `belongs_to` contiene la foreign key.

```ruby
class Book < ApplicationRecord
  belongs_to :author
end
```

**Migración necesaria:**
```ruby
# El libro tiene author_id
class CreateBooks < ActiveRecord::Migration[8.0]
  def change
    create_table :books do |t|
      t.string :title
      t.references :author, foreign_key: true  # Crea author_id
      t.timestamps
    end
  end
end
```

**Diagrama:**
```
books table
├── id
├── title
├── author_id  ─────── FK ──────┐
└── timestamps                   │
                                 │
authors table                    │
├── id  ◄────────────────────────┘
├── name
└── timestamps
```

**Opciones de belongs_to:**

```ruby
class Book < ApplicationRecord
  # Básico
  belongs_to :author
  
  # Opcional (permite nil)
  belongs_to :publisher, optional: true
  
  # Nombre diferente al modelo
  belongs_to :creator, class_name: 'User', foreign_key: 'created_by_id'
  
  # Polimórfico
  belongs_to :commentable, polymorphic: true
  
  # Counter cache (actualiza contador en el padre)
  belongs_to :author, counter_cache: true
  # Requiere: authors.books_count (integer)
  
  # Touch (actualiza updated_at del padre)
  belongs_to :author, touch: true
  
  # Validación automática (default: true)
  belongs_to :author  # Valida que author exista
  belongs_to :publisher, optional: true  # No valida
  
  # Inverse (optimización)
  belongs_to :author, inverse_of: :books
end
```

**Métodos que genera:**

```ruby
book = Book.first

book.author                    # Obtener el autor
book.author = Author.first     # Asignar autor
book.build_author(name: "X")   # Construir sin guardar
book.create_author(name: "X")  # Crear y guardar
book.create_author!(name: "X") # Crear o lanzar error
book.reload_author             # Recargar desde BD
book.author_changed?           # ¿Cambió la asociación?
book.author_previously_changed? # ¿Cambió en último save?
```

---

### 2. has_one - Tiene uno

**Definición:** Un modelo "tiene uno" de otro. La foreign key está en el otro modelo.

```ruby
class User < ApplicationRecord
  has_one :profile
end

class Profile < ApplicationRecord
  belongs_to :user
end
```

**Migración:**
```ruby
# El profile tiene user_id (no al revés)
class CreateProfiles < ActiveRecord::Migration[8.0]
  def change
    create_table :profiles do |t|
      t.references :user, foreign_key: true, null: false
      t.string :bio
      t.string :avatar_url
      t.timestamps
    end
  end
end
```

**Diagrama:**
```
users table
├── id  ◄─────────────────────────┐
├── email                         │
└── timestamps                    │
                                  │
profiles table                    │
├── id                            │
├── user_id  ────── FK ───────────┘
├── bio
└── timestamps

Regla: has_one NUNCA tiene la FK
       belongs_to SIEMPRE tiene la FK
```

**Opciones de has_one:**

```ruby
class User < ApplicationRecord
  # Básico
  has_one :profile
  
  # Qué hacer al eliminar el user
  has_one :profile, dependent: :destroy     # Elimina el profile
  has_one :profile, dependent: :delete      # DELETE sin callbacks
  has_one :profile, dependent: :nullify     # Pone user_id en nil
  has_one :profile, dependent: :restrict_with_error  # Impide eliminar
  
  # Nombre diferente al modelo
  has_one :address, class_name: 'UserAddress', foreign_key: 'owner_id'
  
  # Con condiciones
  has_one :main_address, -> { where(main: true) }, class_name: 'Address'
  
  # A través de otra asociación
  has_one :account, through: :membership
  
  # Ordenar para obtener el primero
  has_one :latest_order, -> { order(created_at: :desc) }, class_name: 'Order'
end
```

**Métodos que genera:**

```ruby
user = User.first

user.profile                     # Obtener profile
user.profile = Profile.new       # Asignar profile
user.build_profile(bio: "...")   # Construir sin guardar
user.create_profile(bio: "...")  # Crear y guardar
user.create_profile!(bio: "...") # Crear o error
user.reload_profile              # Recargar
```

**Ejemplo práctico - Usuario con configuración:**

```ruby
class User < ApplicationRecord
  has_one :setting, dependent: :destroy
  
  # Asegurar que siempre existe
  after_create :create_default_setting
  
  private
  
  def create_default_setting
    create_setting(notifications: true, theme: 'light')
  end
end

class Setting < ApplicationRecord
  belongs_to :user
  
  # Validaciones
  validates :theme, inclusion: { in: %w[light dark] }
end
```

---

### 3. has_many - Tiene muchos

**Definición:** Un modelo "tiene muchos" de otro. La foreign key está en el modelo hijo.

```ruby
class Author < ApplicationRecord
  has_many :books
end

class Book < ApplicationRecord
  belongs_to :author
end
```

**Diagrama:**
```
authors table
├── id  ◄─────────────────────────┐
├── name                          │
└── timestamps                    │
                                  │
books table                       │
├── id                            │
├── title                         │
├── author_id  ────── FK ─────────┘   (puede repetirse)
└── timestamps

Un autor puede tener MUCHOS libros
Cada libro pertenece a UN autor
```

**Opciones de has_many:**

```ruby
class Author < ApplicationRecord
  # Básico
  has_many :books
  
  # Comportamiento al eliminar autor
  has_many :books, dependent: :destroy      # Elimina todos los libros
  has_many :books, dependent: :delete_all   # DELETE sin callbacks
  has_many :books, dependent: :nullify      # author_id = nil
  has_many :books, dependent: :restrict_with_error  # No permite eliminar
  
  # Con scope (condiciones)
  has_many :published_books, -> { where(status: 'published') }, class_name: 'Book'
  has_many :recent_books, -> { where('created_at > ?', 1.month.ago) }, class_name: 'Book'
  has_many :ordered_books, -> { order(title: :asc) }, class_name: 'Book'
  
  # Nombre diferente
  has_many :written_works, class_name: 'Book', foreign_key: 'writer_id'
  
  # A través de otra tabla
  has_many :reviews, through: :books
  
  # Inverse (optimización)
  has_many :books, inverse_of: :author
  
  # Límite
  has_many :top_books, -> { order(sales: :desc).limit(5) }, class_name: 'Book'
end
```

**Métodos que genera:**

```ruby
author = Author.first

# Lectura
author.books                      # Colección de libros
author.books.size                 # Número de libros
author.books.count                # Query COUNT(*)
author.books.empty?               # ¿Sin libros?
author.books.any?                 # ¿Tiene libros?
author.books.many?                # ¿Más de uno?
author.books.first                # Primer libro
author.books.last                 # Último libro
author.books.find(id)             # Buscar por ID
author.books.where(status: 'x')   # Filtrar
author.books.exists?              # ¿Existen?

# Creación
author.books.build(title: "X")    # Construir sin guardar
author.books.new(title: "X")      # Alias de build
author.books.create(title: "X")   # Crear y guardar
author.books.create!(title: "X")  # Crear o error
author.books << Book.new(...)     # Añadir a colección

# Modificación
author.books = [book1, book2]     # Reemplazar todos
author.books.delete(book)         # Quitar (nullify FK)
author.books.destroy(book)        # Eliminar
author.books.clear                # Quitar todos (nullify)
author.books.destroy_all          # Eliminar todos

# IDs
author.book_ids                   # Array de IDs
author.book_ids = [1, 2, 3]       # Asignar por IDs
```

**Ejemplo práctico - Sistema de comentarios:**

```ruby
class Post < ApplicationRecord
  has_many :comments, dependent: :destroy
  has_many :approved_comments, -> { where(approved: true) }, class_name: 'Comment'
  
  def comments_count
    comments.size  # Usa counter si existe
  end
end

class Comment < ApplicationRecord
  belongs_to :post
  belongs_to :user
  
  scope :recent, -> { order(created_at: :desc) }
  scope :approved, -> { where(approved: true) }
end

# Uso
post.comments.approved.recent.limit(10)
post.approved_comments  # Shortcut
```

---

### 4. has_many :through - Muchos a través de

**Definición:** Relación muchos-a-muchos usando una tabla intermedia (join table) con modelo.

```ruby
# Médicos y Pacientes con Citas en el medio
class Doctor < ApplicationRecord
  has_many :appointments
  has_many :patients, through: :appointments
end

class Appointment < ApplicationRecord
  belongs_to :doctor
  belongs_to :patient
  
  # La tabla intermedia puede tener sus propios campos
  # appointment_date, diagnosis, notes, etc.
end

class Patient < ApplicationRecord
  has_many :appointments
  has_many :doctors, through: :appointments
end
```

**Migración:**
```ruby
class CreateAppointments < ActiveRecord::Migration[8.0]
  def change
    create_table :appointments do |t|
      t.references :doctor, foreign_key: true, null: false
      t.references :patient, foreign_key: true, null: false
      t.datetime :scheduled_at
      t.text :notes
      t.string :status, default: 'scheduled'
      t.timestamps
    end
    
    # Índice único para evitar duplicados
    add_index :appointments, [:doctor_id, :patient_id, :scheduled_at], unique: true
  end
end
```

**Diagrama:**
```
doctors table                appointments table              patients table
├── id  ◄───────────────────── doctor_id                    ├── id ◄────────────
├── name                       patient_id ──────────────────┤├── name
└── specialty                  scheduled_at                  └── phone
                               notes
                               status

Doctor ←──── Appointment ────→ Patient
       (join model con datos propios)
```

**Ejemplo práctico - Sistema de cursos:**

```ruby
class Student < ApplicationRecord
  has_many :enrollments
  has_many :courses, through: :enrollments
  
  # Cursos completados
  has_many :completed_enrollments, -> { where(status: 'completed') }, class_name: 'Enrollment'
  has_many :completed_courses, through: :completed_enrollments, source: :course
end
valid
class Enrollment < ApplicationRecord
  belongs_to :student
  belongs_to :course
  
  validates :student_id, uniqueness: { scope: :course_id, message: "ya está inscrito en este curso" }
  
  # Campos propios
  # grade, enrolled_at, completed_at, status, progress
end

class Course < ApplicationRecord
  has_many :enrollments
  has_many :students, through: :enrollments
  
  has_many :active_students, -> { where(enrollments: { status: 'active' }) }, 
           through: :enrollments, source: :student
end
```

**Uso:**
```ruby
student = Student.first
course = Course.first

# Inscribir estudiante
student.courses << course
# O con datos adicionales:
student.enrollments.create(course: course, enrolled_at: Time.current)

# Consultas
student.courses                    # Todos sus cursos
student.completed_courses          # Cursos completados
course.students                    # Todos los estudiantes
course.active_students             # Estudiantes activos

# Acceder al join model
enrollment = student.enrollments.find_by(course: course)
enrollment.update(grade: 95, status: 'completed')
```

**Ventajas sobre has_and_belongs_to_many:**
- Puedes agregar campos a la relación (fecha, estado, puntuación)
- Puedes agregar validaciones y callbacks
- Puedes consultar la tabla intermedia directamente
- Más control y flexibilidad

---

### 5. has_and_belongs_to_many (HABTM) - Muchos a muchos simple

**Definición:** Relación muchos-a-muchos sin modelo intermedio. Solo para relaciones simples sin datos adicionales.

```ruby
class Book < ApplicationRecord
  has_and_belongs_to_many :categories
end

class Category < ApplicationRecord
  has_and_belongs_to_many :books
end
```

**Migración (tabla join sin modelo):**
```ruby
class CreateBooksCategories < ActiveRecord::Migration[8.0]
  def change
    # Nombre de tabla: nombres de modelos en plural, orden alfabético
    create_table :books_categories, id: false do |t|
      t.references :book, foreign_key: true, null: false
      t.references :category, foreign_key: true, null: false
    end
    
    add_index :books_categories, [:book_id, :category_id], unique: true
  end
end
```

**Diagrama:**
```
books table             books_categories (join table)      categories table
├── id ◄───────────────── book_id                         ├── id ◄─────────────
├── title                  category_id ───────────────────┤├── name
└── pages                                                  └── description

NO hay modelo para books_categories
Solo es una tabla de enlace
```

**Uso:**
```ruby
book = Book.first
category = Category.first

# Añadir categorías
book.categories << category
book.category_ids = [1, 2, 3]

# Consultar
book.categories                    # Categorías del libro
category.books                     # Libros de la categoría

# Quitar
book.categories.delete(category)
book.categories.clear
```

**¿Cuándo usar HABTM vs has_many :through?**

| HABTM | has_many :through |
|-------|-------------------|
| Relación simple sin datos extra | Necesitas datos en la relación |
| Sin validaciones en el join | Validaciones y callbacks |
| Sin lógica de negocio | Lógica de negocio en join model |
| Ejemplo: Tags, Categorías | Ejemplo: Inscripciones, Membresías |

**Regla general:** Si alguna vez podrías necesitar agregar información a la relación, usa `has_many :through`.

---

### 6. has_one :through - Uno a través de

**Definición:** Acceder a un modelo a través de una asociación intermedia one-to-one.

```ruby
class User < ApplicationRecord
  has_one :profile
  has_one :avatar, through: :profile
end

class Profile < ApplicationRecord
  belongs_to :user
  has_one :avatar
end

class Avatar < ApplicationRecord
  belongs_to :profile
end
```

**Diagrama:**
```
User ──has_one──▶ Profile ──has_one──▶ Avatar

user.profile         # Perfil directo
user.avatar          # Avatar a través de profile
```

**Otro ejemplo - Cuenta de empresa:**
```ruby
class Supplier < ApplicationRecord
  has_one :account
  has_one :account_history, through: :account
end

class Account < ApplicationRecord
  belongs_to :supplier
  has_one :account_history
end

class AccountHistory < ApplicationRecord
  belongs_to :account
end

# Uso
supplier.account             # Cuenta
supplier.account_history     # Historial a través de cuenta
```

---

### 7. Relaciones Polimórficas

**Definición:** Un modelo puede pertenecer a más de un tipo de modelo usando una sola asociación.

```ruby
# Comentarios que pueden pertenecer a Posts, Photos, Videos, etc.
class Comment < ApplicationRecord
  belongs_to :commentable, polymorphic: true
end

class Post < ApplicationRecord
  has_many :comments, as: :commentable
end

class Photo < ApplicationRecord
  has_many :comments, as: :commentable
end

class Video < ApplicationRecord
  has_many :comments, as: :commentable
end
```

**Migración:**
```ruby
class CreateComments < ActiveRecord::Migration[8.0]
  def change
    create_table :comments do |t|
      t.text :body
      t.references :commentable, polymorphic: true, null: false
      # Esto crea:
      # - commentable_id (integer)
      # - commentable_type (string) - "Post", "Photo", "Video"
      t.references :user, foreign_key: true
      t.timestamps
    end
    
    add_index :comments, [:commentable_type, :commentable_id]
  end
end
```

**Diagrama:**
```
comments table
├── id
├── body
├── commentable_type ─────┬───▶ "Post"  ───▶ posts.id
├── commentable_id        │───▶ "Photo" ───▶ photos.id
├── user_id               └───▶ "Video" ───▶ videos.id
└── timestamps

Un comentario puede pertenecer a cualquier modelo "commentable"
```

**Uso:**
```ruby
# Crear comentarios
post = Post.first
post.comments.create(body: "Great post!", user: current_user)

photo = Photo.first
photo.comments.create(body: "Nice photo!", user: current_user)

# Obtener comentarios
post.comments           # Comentarios del post
photo.comments          # Comentarios de la foto

# Desde el comentario
comment = Comment.first
comment.commentable     # Retorna Post, Photo, o Video
comment.commentable_type  # "Post", "Photo", o "Video"
comment.commentable_id    # ID del objeto
```

**Ejemplo avanzado - Sistema de likes:**
```ruby
class Like < ApplicationRecord
  belongs_to :likeable, polymorphic: true
  belongs_to :user
  
  validates :user_id, uniqueness: { scope: [:likeable_type, :likeable_id] }
end

class Post < ApplicationRecord
  has_many :likes, as: :likeable, dependent: :destroy
  
  def liked_by?(user)
    likes.exists?(user: user)
  end
  
  def likes_count
    likes.count
  end
end

class Comment < ApplicationRecord
  has_many :likes, as: :likeable, dependent: :destroy
end

# Uso
post.likes.create(user: current_user)
post.liked_by?(current_user)  # => true
post.likes_count              # => 1
```

**Polimórfico con has_many :through:**
```ruby
class Tagging < ApplicationRecord
  belongs_to :tag
  belongs_to :taggable, polymorphic: true
end

class Tag < ApplicationRecord
  has_many :taggings
  
  # Para obtener todos los posts con este tag
  has_many :posts, through: :taggings, source: :taggable, source_type: 'Post'
  has_many :photos, through: :taggings, source: :taggable, source_type: 'Photo'
end

class Post < ApplicationRecord
  has_many :taggings, as: :taggable
  has_many :tags, through: :taggings
end
```

---

### 8. Self-Referential Relationships - Auto-referencias

**Definición:** Un modelo se relaciona consigo mismo. Útil para jerarquías y relaciones sociales.

**Ejemplo 1 - Empleados y Managers:**
```ruby
class Employee < ApplicationRecord
  # Un empleado tiene un manager (que también es empleado)
  belongs_to :manager, class_name: 'Employee', optional: true
  
  # Un empleado puede tener subordinados
  has_many :subordinates, class_name: 'Employee', foreign_key: 'manager_id'
end
```

**Migración:**
```ruby
class CreateEmployees < ActiveRecord::Migration[8.0]
  def change
    create_table :employees do |t|
      t.string :name
      t.references :manager, foreign_key: { to_table: :employees }
      t.timestamps
    end
  end
end
```

**Uso:**
```ruby
ceo = Employee.create(name: "CEO")
vp = Employee.create(name: "VP", manager: ceo)
developer = Employee.create(name: "Developer", manager: vp)

ceo.subordinates          # [vp]
vp.manager                # ceo
vp.subordinates           # [developer]
developer.manager         # vp

# Jerarquía completa
def all_subordinates(employee)
  employee.subordinates.flat_map { |sub| [sub] + all_subordinates(sub) }
end
```

**Ejemplo 2 - Seguidores en red social:**
```ruby
class User < ApplicationRecord
  # Relación de seguimiento (quien sigo)
  has_many :active_follows, class_name: 'Follow', foreign_key: 'follower_id', dependent: :destroy
  has_many :following, through: :active_follows, source: :followed
  
  # Relación de seguidores (quienes me siguen)
  has_many :passive_follows, class_name: 'Follow', foreign_key: 'followed_id', dependent: :destroy
  has_many :followers, through: :passive_follows, source: :follower
  
  def follow(other_user)
    following << other_user unless self == other_user
  end
  
  def unfollow(other_user)
    following.delete(other_user)
  end
  
  def following?(other_user)
    following.include?(other_user)
  end
end

class Follow < ApplicationRecord
  belongs_to :follower, class_name: 'User'
  belongs_to :followed, class_name: 'User'
  
  validates :follower_id, uniqueness: { scope: :followed_id }
  validate :cannot_follow_self
  
  private
  
  def cannot_follow_self
    errors.add(:base, "No puedes seguirte a ti mismo") if follower_id == followed_id
  end
end
```

**Migración para Follow:**
```ruby
class CreateFollows < ActiveRecord::Migration[8.0]
  def change
    create_table :follows do |t|
      t.references :follower, null: false, foreign_key: { to_table: :users }
      t.references :followed, null: false, foreign_key: { to_table: :users }
      t.timestamps
    end
    
    add_index :follows, [:follower_id, :followed_id], unique: true
  end
end
```

**Uso:**
```ruby
alice = User.find_by(name: "Alice")
bob = User.find_by(name: "Bob")

alice.follow(bob)
alice.following?(bob)    # => true
bob.followers            # => [alice]
alice.following          # => [bob]
```

**Ejemplo 3 - Categorías con subcategorías:**
```ruby
class Category < ApplicationRecord
  belongs_to :parent, class_name: 'Category', optional: true
  has_many :children, class_name: 'Category', foreign_key: 'parent_id'
  
  scope :roots, -> { where(parent_id: nil) }
  
  def ancestors
    parent ? [parent] + parent.ancestors : []
  end
  
  def descendants
    children.flat_map { |child| [child] + child.descendants }
  end
  
  def depth
    ancestors.count
  end
  
  def root?
    parent_id.nil?
  end
  
  def full_path
    (ancestors.reverse + [self]).map(&:name).join(' > ')
  end
end

# Uso
electronics = Category.create(name: "Electronics")
phones = Category.create(name: "Phones", parent: electronics)
smartphones = Category.create(name: "Smartphones", parent: phones)

smartphones.full_path  # => "Electronics > Phones > Smartphones"
electronics.descendants  # => [phones, smartphones]
Category.roots         # => [electronics, ...]
```

---

### 9. STI - Single Table Inheritance

**Definición:** Múltiples modelos comparten una sola tabla, diferenciados por una columna `type`.

```ruby
# Todos los vehículos en una tabla
class Vehicle < ApplicationRecord
  # Campos comunes: brand, model, year, color
end

class Car < Vehicle
  # Campos específicos se manejan con validaciones
  def doors
    4
  end
end

class Motorcycle < Vehicle
  def doors
    0
  end
end

class Truck < Vehicle
  def max_load
    attributes['max_load'] || 1000
  end
end
```

**Migración:**
```ruby
class CreateVehicles < ActiveRecord::Migration[8.0]
  def change
    create_table :vehicles do |t|
      t.string :type, null: false  # "Car", "Motorcycle", "Truck"
      t.string :brand
      t.string :model
      t.integer :year
      t.string :color
      t.integer :max_load  # Solo para Trucks
      t.timestamps
    end
    
    add_index :vehicles, :type
  end
end
```

**Uso:**
```ruby
Car.create(brand: "Toyota", model: "Camry", year: 2024)
Motorcycle.create(brand: "Honda", model: "CBR", year: 2024)

Vehicle.all          # Todos los vehículos
Car.all              # Solo carros
Motorcycle.count     # Contar motos

# Rails maneja el type automáticamente
car = Car.first
car.type             # => "Car"
car.is_a?(Vehicle)   # => true
```

**Cuándo usar STI:**
- Modelos comparten la mayoría de atributos
- Comportamiento diferente pero datos similares
- No muchos campos específicos por tipo

**Cuándo NO usar STI:**
- Modelos tienen muchos atributos diferentes
- Muchas columnas serían nil para ciertos tipos
- Mejor usar polimorfismo o tablas separadas

---

### Resumen de Relaciones

| Relación | Descripción | FK en |
|----------|-------------|-------|
| `belongs_to` | Pertenece a uno | Este modelo |
| `has_one` | Tiene uno | Otro modelo |
| `has_many` | Tiene muchos | Otro modelo |
| `has_many :through` | Muchos a muchos con join model | Join table |
| `has_and_belongs_to_many` | Muchos a muchos simple | Join table (sin modelo) |
| `has_one :through` | Uno a través de otro | Join model |
| Polimórfico | Pertenece a varios tipos | Este modelo (type + id) |
| Self-referential | Se relaciona consigo mismo | Este modelo |
| STI | Herencia en una tabla | Una tabla con `type` |

---

## Próximos Pasos

¡Excelente! Ahora conoces todos los tipos de relaciones en Rails.

**Siguiente:** [06 - Configuración de Emails](06-email-configuration.md) - Configuraremos Letter Opener para desarrollo local.

## Conceptos Aprendidos

- Relaciones `has_many` y `belongs_to`
- Foreign keys y references
- `dependent: :destroy`
- `optional: true`
- Eager loading con `includes`
- `collection_select` para formularios
- Autorización (solo el dueño puede editar)
- Consultas con relaciones
- Todos los tipos de relaciones de Rails
- Relaciones polimórficas
- Self-referential relationships
- Single Table Inheritance (STI)

---

**Comandos Resumen:**
```bash
# Añadir relaciones
rails generate migration AddUserToBooks user:references
rails generate migration AddAuthorToBooks author:references
rails db:migrate

# Join table para HABTM
rails generate migration CreateBooksCategories

# Tabla polimórfica
rails generate migration CreateComments body:text commentable:references{polymorphic}

# Probar en consola
rails console
user = User.first
user.books
```

