# 02 - CRUD Manual (Sin Scaffold)

## ¿Qué vamos a hacer?

Vamos a crear un CRUD completo para **Libros** de forma manual, sin usar scaffold. Esto significa que crearemos cada componente uno por uno:
- Modelo (Model)
- Migración (Database)
- Controlador (Controller)
- Vistas (Views)
- Rutas (Routes)

## ¿Por qué hacerlo manualmente?

**Ventajas de crear CRUD manualmente:**
- Entiendes exactamente qué hace cada parte
- Control total sobre el código generado
- Aprendes la arquitectura MVC de Rails
- Código más limpio y personalizado

**Desventajas:**
- Toma más tiempo
- Más propenso a errores de sintaxis

## Arquitectura MVC

Antes de empezar, entendamos cómo funciona MVC en Rails:

```
Usuario → Rutas → Controlador → Modelo → Base de Datos
                       ↓
                    Vista → Usuario
```

1. **Usuario** hace una petición (ej: `/books`)
2. **Rutas** dirigen la petición al controlador correcto
3. **Controlador** pide datos al modelo
4. **Modelo** consulta la base de datos
5. **Controlador** pasa los datos a la vista
6. **Vista** renderiza HTML y lo envía al usuario

## Paso a Paso: CRUD de Libros

### Paso 1: Crear el Modelo

```bash
# Generar el modelo Book con sus atributos
rails generate model Book title:string author:string isbn:string pages:integer published_date:date description:text
```

**¿Qué hace este comando?**
- Crea `app/models/book.rb` (el modelo)
- Crea una migración en `db/migrate/XXXXXX_create_books.rb`
- Crea archivos de prueba (test)

**Tipos de datos explicados:**
- `string` - Texto corto (hasta 255 caracteres) - Ej: título, autor
- `text` - Texto largo (sin límite) - Ej: descripción
- `integer` - Números enteros - Ej: páginas
- `date` - Fechas - Ej: fecha de publicación

### Paso 2: Revisar la Migración

Abre `db/migrate/XXXXXX_create_books.rb`:

```ruby
class CreateBooks < ActiveRecord::Migration[7.2]
  def change
    create_table :books do |t|
      t.string :title
      t.string :author
      t.string :isbn
      t.integer :pages
      t.date :published_date
      t.text :description

      t.timestamps
    end
  end
end
```

**¿Qué significa esto?**
- `create_table :books` - Crea la tabla "books" en la base de datos
- `t.string :title` - Columna "title" de tipo string
- `t.timestamps` - Añade automáticamente `created_at` y `updated_at`

**¿Por qué timestamps?**
- `created_at` - Guarda cuándo se creó el registro
- `updated_at` - Guarda cuándo se actualizó por última vez
- Rails los maneja automáticamente

### Paso 3: Ejecutar la Migración

```bash
# Aplicar la migración a la base de datos
rails db:migrate
```

**¿Qué hace este comando?**
- Ejecuta la migración
- Crea la tabla `books` en PostgreSQL
- Actualiza `db/schema.rb` (esquema de la base de datos)

**Verificar:**
```bash
# Ver el esquema de la base de datos
cat db/schema.rb
```

### Paso 4: Añadir Validaciones al Modelo

Edita `app/models/book.rb`:

```ruby
class Book < ApplicationRecord
  # Validaciones
  validates :title, presence: true, length: { minimum: 1, maximum: 200 }
  validates :author, presence: true
  validates :isbn, uniqueness: true, allow_blank: true
  validates :pages, numericality: { greater_than: 0 }, allow_nil: true
  
  # Scope para ordenar por título
  scope :ordered_by_title, -> { order(title: :asc) }
  
  # Método personalizado
  def full_info
    "#{title} por #{author}"
  end
end
```

**¿Qué hacen estas validaciones?**
- `presence: true` - El campo no puede estar vacío
- `length: { minimum: 1, maximum: 200 }` - Longitud entre 1 y 200 caracteres
- `uniqueness: true` - No puede haber dos libros con el mismo ISBN
- `numericality: { greater_than: 0 }` - Debe ser un número mayor que 0
- `allow_blank: true` - Permite que el campo esté vacío
- `allow_nil: true` - Permite que el campo sea nil

**¿Qué es un scope?**
- Un scope es una consulta reutilizable
- `ordered_by_title` devuelve libros ordenados alfabéticamente
- Uso: `Book.ordered_by_title`

### Paso 5: Crear el Controlador

```bash
# Generar el controlador Books (sin vistas automáticas)
rails generate controller Books --skip-template-engine
```

**¿Qué hace `--skip-template-engine`?**
- No genera vistas automáticamente
- Queremos crearlas manualmente para aprender

Edita `app/controllers/books_controller.rb`:

```ruby
class BooksController < ApplicationController
  # Ejecutar set_book antes de show, edit, update, destroy
  before_action :set_book, only: [:show, :edit, :update, :destroy]
  
  # GET /books
  # Muestra todos los libros
  def index
    @books = Book.ordered_by_title
  end
  
  # GET /books/:id
  # Muestra un libro específico
  def show
    # @book ya está definido por set_book
  end
  
  # GET /books/new
  # Formulario para crear un nuevo libro
  def new
    @book = Book.new
  end
  
  # POST /books
  # Crea un nuevo libro en la base de datos
  def create
    @book = Book.new(book_params)
    
    if @book.save
      redirect_to @book, notice: 'Libro creado exitosamente.'
    else
      render :new, status: :unprocessable_entity
    end
  end
  
  # GET /books/:id/edit
  # Formulario para editar un libro existente
  def edit
    # @book ya está definido por set_book
  end
  
  # PATCH/PUT /books/:id
  # Actualiza un libro en la base de datos
  def update
    if @book.update(book_params)
      redirect_to @book, notice: 'Libro actualizado exitosamente.'
    else
      render :edit, status: :unprocessable_entity
    end
  end
  
  # DELETE /books/:id
  # Elimina un libro de la base de datos
  def destroy
    @book.destroy
    redirect_to books_url, notice: 'Libro eliminado exitosamente.'
  end
  
  private
  
  # Encuentra un libro por ID
  def set_book
    @book = Book.find(params[:id])
  end
  
  # Parámetros permitidos (seguridad)
  def book_params
    params.require(:book).permit(:title, :author, :isbn, :pages, :published_date, :description)
  end
end
```

**Explicación detallada del controlador:**

**before_action:**
- `before_action :set_book` - Ejecuta `set_book` antes de ciertas acciones
- Evita repetir código

**Acciones CRUD:**
- `index` - Lista todos (READ all)
- `show` - Muestra uno (READ one)
- `new` - Formulario para crear (no guarda nada)
- `create` - Guarda en BD (CREATE)
- `edit` - Formulario para editar (no actualiza nada)
- `update` - Actualiza en BD (UPDATE)
- `destroy` - Elimina de BD (DELETE)

**book_params (Strong Parameters):**
- Seguridad de Rails
- Solo permite los atributos especificados
- Previene ataques de mass assignment

**redirect_to vs render:**
- `redirect_to` - Nueva petición HTTP (cambia URL)
- `render` - Muestra una vista (mantiene URL)

### Paso 6: Configurar las Rutas

Edita `config/routes.rb`:

```ruby
Rails.application.routes.draw do
  root "pages#home"
  
  # Rutas RESTful para books
  resources :books
end
```

**¿Qué hace `resources :books`?**
Crea automáticamente estas 7 rutas:

| Verbo HTTP | Ruta | Acción | Propósito |
|------------|------|--------|-----------|
| GET | /books | index | Listar todos |
| GET | /books/:id | show | Mostrar uno |
| GET | /books/new | new | Formulario nuevo |
| POST | /books | create | Crear |
| GET | /books/:id/edit | edit | Formulario editar |
| PATCH/PUT | /books/:id | update | Actualizar |
| DELETE | /books/:id | destroy | Eliminar |

**Verificar rutas:**
```bash
# Ver todas las rutas de la aplicación
rails routes | grep books
```

### Paso 7: Crear las Vistas

#### 7.1 Layout de Aplicación

Primero, actualiza `app/views/layouts/application.html.erb`:

```erb
<!DOCTYPE html>
<html>
  <head>
    <title>Biblioteca</title>
    <meta name="viewport" content="width=device-width,initial-scale=1">
    <%= csrf_meta_tags %>
    <%= csp_meta_tag %>
    <%= stylesheet_link_tag "tailwind", "inter-font", "data-turbo-track": "reload" %>
    <%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>
    <%= javascript_importmap_tags %>
  </head>

  <body class="bg-gray-50">
    <!-- Navbar -->
    <nav class="bg-white shadow-lg">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div class="flex justify-between h-16">
          <div class="flex items-center">
            <%= link_to "Biblioteca", root_path, class: "text-2xl font-bold text-blue-600" %>
          </div>
          <div class="flex items-center space-x-4">
            <%= link_to "Libros", books_path, class: "text-gray-700 hover:text-blue-600 px-3 py-2 rounded-md" %>
          </div>
        </div>
      </div>
    </nav>
    
    <!-- Flash messages -->
    <% if notice %>
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 mt-4">
        <div class="bg-green-100 border-l-4 border-green-500 text-green-700 p-4 rounded">
          <%= notice %>
        </div>
      </div>
    <% end %>
    
    <% if alert %>
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 mt-4">
        <div class="bg-red-100 border-l-4 border-red-500 text-red-700 p-4 rounded">
          <%= alert %>
        </div>
      </div>
    <% end %>
    
    <!-- Main content -->
    <main class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      <%= yield %>
    </main>
  </body>
</html>
```

#### 7.2 Vista Index (Listar todos)

Crea `app/views/books/index.html.erb`:

```erb
<div class="mb-6 flex justify-between items-center">
  <h1 class="text-3xl font-bold text-gray-900">Libros</h1>
  <%= link_to "Nuevo Libro", new_book_path, class: "bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded" %>
</div>

<% if @books.any? %>
  <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
    <% @books.each do |book| %>
      <div class="bg-white rounded-lg shadow-md p-6 hover:shadow-xl transition-shadow">
        <h2 class="text-xl font-bold text-gray-800 mb-2">
          <%= book.title %>
        </h2>
        <p class="text-gray-600 mb-2">
          <span class="font-semibold">Autor:</span> <%= book.author %>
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
          <%= link_to "Editar", edit_book_path(book), class: "bg-yellow-500 hover:bg-yellow-600 text-white px-3 py-1 rounded text-sm" %>
          <%= button_to "Eliminar", book, method: :delete, data: { turbo_confirm: "¿Estás seguro?" }, class: "bg-red-500 hover:bg-red-600 text-white px-3 py-1 rounded text-sm" %>
        </div>
      </div>
    <% end %>
  </div>
<% else %>
  <div class="bg-yellow-100 border-l-4 border-yellow-500 text-yellow-700 p-4 rounded">
    <p>No hay libros registrados. <%= link_to "Crea el primero", new_book_path, class: "underline font-semibold" %></p>
  </div>
<% end %>
```

**Explicación de ERB:**
- `<%= %>` - Imprime el resultado
- `<% %>` - Ejecuta código sin imprimir
- `@books.each do |book|` - Itera sobre cada libro
- `link_to` - Crea un enlace
- `button_to` - Crea un botón (para DELETE)

#### 7.3 Vista Show (Mostrar uno)

Crea `app/views/books/show.html.erb`:

```erb
<div class="bg-white rounded-lg shadow-lg p-8">
  <div class="mb-6">
    <%= link_to "← Volver a libros", books_path, class: "text-blue-600 hover:text-blue-800" %>
  </div>
  
  <h1 class="text-4xl font-bold text-gray-900 mb-4">
    <%= @book.title %>
  </h1>
  
  <div class="space-y-4">
    <div>
      <span class="font-semibold text-gray-700">Autor:</span>
      <span class="text-gray-900"><%= @book.author %></span>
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
        <p class="text-gray-900 mt-2"><%= @book.description %></p>
      </div>
    <% end %>
    
    <div class="text-sm text-gray-500 mt-6">
      <p>Creado: <%= @book.created_at.strftime("%d/%m/%Y %H:%M") %></p>
      <p>Última actualización: <%= @book.updated_at.strftime("%d/%m/%Y %H:%M") %></p>
    </div>
  </div>
  
  <div class="mt-8 flex space-x-4">
    <%= link_to "Editar", edit_book_path(@book), class: "bg-yellow-500 hover:bg-yellow-600 text-white font-bold py-2 px-4 rounded" %>
    <%= button_to "Eliminar", @book, method: :delete, data: { turbo_confirm: "¿Estás seguro de eliminar este libro?" }, class: "bg-red-500 hover:bg-red-600 text-white font-bold py-2 px-4 rounded" %>
  </div>
</div>
```

#### 7.4 Partial del Formulario

Crea `app/views/books/_form.html.erb`:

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
    <%= form.label :author, "Autor", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.text_field :author, class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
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

**¿Qué es un partial?**
- Archivo que empieza con `_` (ej: `_form.html.erb`)
- Se puede reutilizar en múltiples vistas
- Evita duplicar código

**form_with:**
- Helper de Rails para crear formularios
- `model: book` - Sabe si es nuevo o edición
- Genera automáticamente la ruta correcta (POST o PATCH)

#### 7.5 Vista New (Formulario nuevo)

Crea `app/views/books/new.html.erb`:

```erb
<div class="max-w-2xl mx-auto">
  <div class="mb-6">
    <%= link_to "← Volver a libros", books_path, class: "text-blue-600 hover:text-blue-800" %>
  </div>
  
  <div class="bg-white rounded-lg shadow-lg p-8">
    <h1 class="text-3xl font-bold text-gray-900 mb-6">Nuevo Libro</h1>
    <%= render "form", book: @book %>
  </div>
</div>
```

#### 7.6 Vista Edit (Formulario editar)

Crea `app/views/books/edit.html.erb`:

```erb
<div class="max-w-2xl mx-auto">
  <div class="mb-6">
    <%= link_to "← Volver a libros", books_path, class: "text-blue-600 hover:text-blue-800" %>
  </div>
  
  <div class="bg-white rounded-lg shadow-lg p-8">
    <h1 class="text-3xl font-bold text-gray-900 mb-6">Editar Libro</h1>
    <%= render "form", book: @book %>
  </div>
</div>
```

**¿Por qué new y edit usan el mismo partial?**
- Evita duplicar el código del formulario
- `form_with(model: @book)` detecta automáticamente si es nuevo o edición
- Si `@book` es nuevo → POST a `/books`
- Si `@book` existe → PATCH a `/books/:id`

### Paso 8: Probar el CRUD

```bash
# Asegúrate de que el servidor está corriendo
bin/dev
```

Abre `http://localhost:3000/books` y prueba:

1. **Crear** - Click en "Nuevo Libro", llena el formulario
2. **Leer** - Ve la lista de libros y click en "Ver"
3. **Actualizar** - Click en "Editar", modifica y guarda
4. **Eliminar** - Click en "Eliminar" y confirma

## Mejoras Opcionales

### Añadir Paginación

Añade la gema Kaminari al `Gemfile`:

```ruby
gem 'kaminari'
```

```bash
bundle install
```

Actualiza el controlador:

```ruby
def index
  @books = Book.ordered_by_title.page(params[:page]).per(9)
end
```

Añade a la vista `index.html.erb`:

```erb
<div class="mt-8">
  <%= paginate @books %>
</div>
```

### Añadir Búsqueda

Actualiza el controlador:

```ruby
def index
  @books = Book.ordered_by_title
  
  if params[:search].present?
    @books = @books.where("title ILIKE ? OR author ILIKE ?", 
                          "%#{params[:search]}%", 
                          "%#{params[:search]}%")
  end
  
  @books = @books.page(params[:page]).per(9)
end
```

Añade al inicio de `index.html.erb`:

```erb
<%= form_with url: books_path, method: :get, class: "mb-6" do |form| %>
  <div class="flex">
    <%= form.text_field :search, 
        value: params[:search], 
        placeholder: "Buscar por título o autor...",
        class: "flex-1 px-4 py-2 border border-gray-300 rounded-l-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
    <%= form.submit "Buscar", class: "bg-blue-600 hover:bg-blue-700 text-white font-bold px-6 py-2 rounded-r-md" %>
  </div>
<% end %>
```

## Checklist de Verificación

- [ ] Modelo `Book` creado con validaciones
- [ ] Migración ejecutada correctamente
- [ ] Controlador con las 7 acciones RESTful
- [ ] Rutas configuradas con `resources :books`
- [ ] Vista index muestra todos los libros
- [ ] Vista show muestra un libro
- [ ] Vista new/edit con formulario funcionando
- [ ] Puedes crear, leer, actualizar y eliminar libros
- [ ] Flash messages aparecen correctamente
- [ ] Validaciones funcionan (prueba enviar formulario vacío)

## Errores Comunes

### "Couldn't find Book with 'id'=X"
- El libro no existe en la base de datos
- Verifica que el ID sea correcto

### "Validation failed: Title can't be blank"
- Las validaciones están funcionando
- Llena los campos requeridos

### Formulario no guarda
- Revisa `book_params` en el controlador
- Asegúrate de permitir todos los atributos necesarios

### Estilos no se aplican
- Reinicia `bin/dev`
- Verifica que las clases de Tailwind estén correctas

## Resumen de Archivos Creados

```
app/
├── models/
│   └── book.rb                    # Modelo con validaciones
├── controllers/
│   └── books_controller.rb        # Controlador con 7 acciones
└── views/
    ├── layouts/
    │   └── application.html.erb   # Layout principal
    └── books/
        ├── index.html.erb         # Lista de libros
        ├── show.html.erb          # Detalle de libro
        ├── new.html.erb           # Formulario nuevo
        ├── edit.html.erb          # Formulario editar
        └── _form.html.erb         # Partial del formulario

config/
└── routes.rb                      # Rutas RESTful

db/
├── migrate/
│   └── XXXXXX_create_books.rb    # Migración
└── schema.rb                      # Esquema actualizado
```

## Próximos Pasos

¡Felicidades! Has creado tu primer CRUD manual en Rails.

**Siguiente:** [03 - CRUD con Scaffold](03-scaffold-crud.md) - Verás cómo Rails puede generar todo esto automáticamente.

## Conceptos Aprendidos

- Arquitectura MVC
- Migraciones de base de datos
- Validaciones de modelo
- Controladores RESTful
- Rutas resources
- Vistas con ERB
- Partials
- Form helpers
- Strong parameters
- Flash messages

---

**Comandos Resumen:**
```bash
# Crear modelo
rails generate model Book title:string author:string isbn:string pages:integer published_date:date description:text

# Migrar
rails db:migrate

# Crear controlador
rails generate controller Books --skip-template-engine

# Ver rutas
rails routes | grep books
```
