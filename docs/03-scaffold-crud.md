# 03 - CRUD con Scaffold

## ¿Qué vamos a hacer?

Vamos a crear un CRUD completo para **Autores** usando el generador `scaffold` de Rails. Esto generará automáticamente:
- Modelo
- Migración
- Controlador
- Vistas (index, show, new, edit, _form)
- Rutas
- Tests

## ¿Qué es Scaffold?

**Scaffold** es un generador de Rails que crea todo el código necesario para un CRUD en un solo comando.

### Ventajas del Scaffold
- Muy rápido (1 comando vs muchos archivos)
- Genera código siguiendo convenciones de Rails
- Perfecto para prototipos rápidos
- Incluye tests automáticamente

### Desventajas del Scaffold
- Genera mucho código que quizás no necesites
- Menos control sobre el código generado
- Puede ser confuso para principiantes
- Necesitas personalizar las vistas generadas

## Manual vs Scaffold: ¿Cuándo usar cada uno?

| Situación | Recomendación |
|-----------|---------------|
| Estás aprendiendo Rails | Manual (entiendes cada parte) |
| Prototipo rápido | Scaffold (velocidad) |
| Proyecto de producción | Manual (control total) |
| CRUD simple y estándar | Scaffold (ahorra tiempo) |
| CRUD con lógica compleja | Manual (más flexible) |

## Paso a Paso: CRUD de Autores con Scaffold

### Paso 1: Generar el Scaffold

```bash
# Generar scaffold completo para Author
rails generate scaffold Author name:string bio:text birth_date:date nationality:string email:string website:string
```

**¿Qué hace este comando?**

Genera automáticamente:

```
create  db/migrate/XXXXXX_create_authors.rb    # Migración
create  app/models/author.rb                   # Modelo
create  app/controllers/authors_controller.rb  # Controlador
create  app/views/authors/index.html.erb       # Vista: lista
create  app/views/authors/show.html.erb        # Vista: detalle
create  app/views/authors/new.html.erb         # Vista: nuevo
create  app/views/authors/edit.html.erb        # Vista: editar
create  app/views/authors/_form.html.erb       # Partial: formulario
create  app/views/authors/_author.html.erb     # Partial: autor individual
invoke  resource_route                          # Añade routes
create  test/models/author_test.rb             # Test del modelo
create  test/controllers/authors_controller_test.rb  # Test del controlador
create  test/system/authors_test.rb            # Test del sistema
```

**Comparación con CRUD manual:**
- Manual: ~6 comandos + editar múltiples archivos
- Scaffold: 1 comando

### Paso 2: Revisar la Migración Generada

Abre `db/migrate/XXXXXX_create_authors.rb`:

```ruby
class CreateAuthors < ActiveRecord::Migration[7.2]
  def change
    create_table :authors do |t|
      t.string :name
      t.text :bio
      t.date :birth_date
      t.string :nationality
      t.string :email
      t.string :website

      t.timestamps
    end
  end
end
```

**Es idéntica a la que crearíamos manualmente.**

### Paso 3: Ejecutar la Migración

```bash
# Aplicar la migración
rails db:migrate
```

### Paso 4: Revisar el Modelo Generado

Abre `app/models/author.rb`:

```ruby
class Author < ApplicationRecord
end
```

**¡Está vacío!** Scaffold no genera validaciones automáticamente.

Vamos a añadirlas:

```ruby
class Author < ApplicationRecord
  # Validaciones
  validates :name, presence: true, length: { minimum: 2, maximum: 100 }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :website, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]) }, allow_blank: true
  
  # Asociación con libros (la crearemos después)
  has_many :books, dependent: :destroy
  
  # Scopes
  scope :ordered_by_name, -> { order(name: :asc) }
  
  # Métodos personalizados
  def age
    return nil unless birth_date
    ((Time.zone.now - birth_date.to_time) / 1.year.seconds).floor
  end
  
  def full_info
    info = name
    info += " (#{nationality})" if nationality.present?
    info
  end
end
```

**¿Por qué añadir validaciones manualmente?**
- Scaffold genera la estructura, tú añades la lógica de negocio
- Las validaciones dependen de tus requisitos específicos

### Paso 5: Revisar el Controlador Generado

Abre `app/controllers/authors_controller.rb`:

```ruby
class AuthorsController < ApplicationController
  before_action :set_author, only: %i[ show edit update destroy ]

  # GET /authors
  def index
    @authors = Author.all
  end

  # GET /authors/1
  def show
  end

  # GET /authors/new
  def new
    @author = Author.new
  end

  # GET /authors/1/edit
  def edit
  end

  # POST /authors
  def create
    @author = Author.new(author_params)

    if @author.save
      redirect_to @author, notice: "Author was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /authors/1
  def update
    if @author.update(author_params)
      redirect_to @author, notice: "Author was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /authors/1
  def destroy
    @author.destroy!
    redirect_to authors_url, notice: "Author was successfully destroyed."
  end

  private
    def set_author
      @author = Author.find(params[:id])
    end

    def author_params
      params.require(:author).permit(:name, :bio, :birth_date, :nationality, :email, :website)
    end
end
```

**¡Es casi idéntico al que creamos manualmente!**

Vamos a mejorarlo:

```ruby
class AuthorsController < ApplicationController
  before_action :set_author, only: %i[ show edit update destroy ]

  def index
    @authors = Author.ordered_by_name
  end

  def show
    # @author ya está definido por set_author
  end

  def new
    @author = Author.new
  end

  def edit
    # @author ya está definido por set_author
  end

  def create
    @author = Author.new(author_params)

    if @author.save
      redirect_to @author, notice: "Autor creado exitosamente."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @author.update(author_params)
      redirect_to @author, notice: "Autor actualizado exitosamente."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @author.destroy
    redirect_to authors_url, notice: "Autor eliminado exitosamente."
  end

  private
    def set_author
      @author = Author.find(params[:id])
    end

    def author_params
      params.require(:author).permit(:name, :bio, :birth_date, :nationality, :email, :website)
    end
end
```

**Cambios realizados:**
- Usamos `ordered_by_name` en index
- Mensajes en español
- Removimos `destroy!` (el `!` lanza excepción si falla)

### Paso 6: Revisar las Rutas Generadas

Abre `config/routes.rb`:

```ruby
Rails.application.routes.draw do
  resources :authors
  resources :books
  root "pages#home"
end
```

**Scaffold añadió automáticamente `resources :authors`**

Verifica las rutas:

```bash
rails routes | grep authors
```

Salida:
```
    authors GET    /authors          authors#index
            POST   /authors          authors#create
 new_author GET    /authors/new      authors#new
edit_author GET    /authors/:id/edit authors#edit
     author GET    /authors/:id      authors#show
            PATCH  /authors/:id      authors#update
            DELETE /authors/:id      authors#destroy
```

### Paso 7: Personalizar las Vistas

Las vistas generadas por scaffold son funcionales pero básicas. Vamos a mejorarlas con Tailwind.

#### 7.1 Vista Index

Reemplaza `app/views/authors/index.html.erb`:

```erb
<div class="mb-6 flex justify-between items-center">
  <h1 class="text-3xl font-bold text-gray-900">Autores</h1>
  <%= link_to "Nuevo Autor", new_author_path, class: "bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded" %>
</div>

<% if @authors.any? %>
  <div class="bg-white shadow-md rounded-lg overflow-hidden">
    <table class="min-w-full divide-y divide-gray-200">
      <thead class="bg-gray-50">
        <tr>
          <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Nombre</th>
          <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Nacionalidad</th>
          <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Email</th>
          <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Acciones</th>
        </tr>
      </thead>
      <tbody class="bg-white divide-y divide-gray-200">
        <% @authors.each do |author| %>
          <tr class="hover:bg-gray-50">
            <td class="px-6 py-4 whitespace-nowrap">
              <div class="text-sm font-medium text-gray-900"><%= author.name %></div>
            </td>
            <td class="px-6 py-4 whitespace-nowrap">
              <div class="text-sm text-gray-500"><%= author.nationality || "N/A" %></div>
            </td>
            <td class="px-6 py-4 whitespace-nowrap">
              <div class="text-sm text-gray-500"><%= author.email || "N/A" %></div>
            </td>
            <td class="px-6 py-4 whitespace-nowrap text-sm font-medium space-x-2">
              <%= link_to "Ver", author, class: "text-blue-600 hover:text-blue-900" %>
              <%= link_to "Editar", edit_author_path(author), class: "text-yellow-600 hover:text-yellow-900" %>
              <%= button_to "Eliminar", author, method: :delete, data: { turbo_confirm: "¿Estás seguro?" }, class: "text-red-600 hover:text-red-900" %>
            </td>
          </tr>
        <% end %>
      </tbody>
    </table>
  </div>
<% else %>
  <div class="bg-yellow-100 border-l-4 border-yellow-500 text-yellow-700 p-4 rounded">
    <p>No hay autores registrados. <%= link_to "Crea el primero", new_author_path, class: "underline font-semibold" %></p>
  </div>
<% end %>
```

**Diferencia con la vista generada:**
- Vista generada: Lista simple sin estilos
- Vista personalizada: Tabla con Tailwind, más profesional

#### 7.2 Vista Show

Reemplaza `app/views/authors/show.html.erb`:

```erb
<div class="bg-white rounded-lg shadow-lg p-8">
  <div class="mb-6">
    <%= link_to "← Volver a autores", authors_path, class: "text-blue-600 hover:text-blue-800" %>
  </div>
  
  <h1 class="text-4xl font-bold text-gray-900 mb-6">
    <%= @author.name %>
  </h1>
  
  <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
    <div>
      <h2 class="text-lg font-semibold text-gray-700 mb-4">Información Personal</h2>
      
      <% if @author.nationality.present? %>
        <div class="mb-3">
          <span class="font-semibold text-gray-700">Nacionalidad:</span>
          <span class="text-gray-900"><%= @author.nationality %></span>
        </div>
      <% end %>
      
      <% if @author.birth_date.present? %>
        <div class="mb-3">
          <span class="font-semibold text-gray-700">Fecha de nacimiento:</span>
          <span class="text-gray-900"><%= @author.birth_date.strftime("%d/%m/%Y") %></span>
          <% if @author.age %>
            <span class="text-gray-600">(<%= @author.age %> años)</span>
          <% end %>
        </div>
      <% end %>
      
      <% if @author.email.present? %>
        <div class="mb-3">
          <span class="font-semibold text-gray-700">Email:</span>
          <span class="text-gray-900"><%= mail_to @author.email %></span>
        </div>
      <% end %>
      
      <% if @author.website.present? %>
        <div class="mb-3">
          <span class="font-semibold text-gray-700">Sitio web:</span>
          <span class="text-gray-900"><%= link_to @author.website, @author.website, target: "_blank", class: "text-blue-600 hover:underline" %></span>
        </div>
      <% end %>
    </div>
    
    <div>
      <h2 class="text-lg font-semibold text-gray-700 mb-4">Biografía</h2>
      <% if @author.bio.present? %>
        <p class="text-gray-900 leading-relaxed"><%= simple_format(@author.bio) %></p>
      <% else %>
        <p class="text-gray-500 italic">No hay biografía disponible.</p>
      <% end %>
    </div>
  </div>
  
  <div class="mt-8 flex space-x-4">
    <%= link_to "Editar", edit_author_path(@author), class: "bg-yellow-500 hover:bg-yellow-600 text-white font-bold py-2 px-4 rounded" %>
    <%= button_to "Eliminar", @author, method: :delete, data: { turbo_confirm: "¿Estás seguro de eliminar este autor?" }, class: "bg-red-500 hover:bg-red-600 text-white font-bold py-2 px-4 rounded" %>
  </div>
</div>
```

#### 7.3 Partial del Formulario

Reemplaza `app/views/authors/_form.html.erb`:

```erb
<%= form_with(model: author, class: "space-y-6") do |form| %>
  <% if author.errors.any? %>
    <div class="bg-red-100 border-l-4 border-red-500 text-red-700 p-4 rounded">
      <h3 class="font-bold mb-2"><%= pluralize(author.errors.count, "error") %> impidieron guardar este autor:</h3>
      <ul class="list-disc list-inside">
        <% author.errors.full_messages.each do |message| %>
          <li><%= message %></li>
        <% end %>
      </ul>
    </div>
  <% end %>

  <div>
    <%= form.label :name, "Nombre", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.text_field :name, class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
  </div>

  <div>
    <%= form.label :nationality, "Nacionalidad", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.text_field :nationality, class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
  </div>

  <div>
    <%= form.label :birth_date, "Fecha de nacimiento", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.date_field :birth_date, class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
  </div>

  <div>
    <%= form.label :email, "Email", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.email_field :email, class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
  </div>

  <div>
    <%= form.label :website, "Sitio web", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.url_field :website, placeholder: "https://ejemplo.com", class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
  </div>

  <div>
    <%= form.label :bio, "Biografía", class: "block text-sm font-medium text-gray-700 mb-2" %>
    <%= form.text_area :bio, rows: 6, class: "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500" %>
  </div>

  <div class="flex space-x-4">
    <%= form.submit "Guardar", class: "bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded cursor-pointer" %>
    <%= link_to "Cancelar", authors_path, class: "bg-gray-500 hover:bg-gray-600 text-white font-bold py-2 px-4 rounded" %>
  </div>
<% end %>
```

#### 7.4 Vista New

Reemplaza `app/views/authors/new.html.erb`:

```erb
<div class="max-w-2xl mx-auto">
  <div class="mb-6">
    <%= link_to "← Volver a autores", authors_path, class: "text-blue-600 hover:text-blue-800" %>
  </div>
  
  <div class="bg-white rounded-lg shadow-lg p-8">
    <h1 class="text-3xl font-bold text-gray-900 mb-6">Nuevo Autor</h1>
    <%= render "form", author: @author %>
  </div>
</div>
```

#### 7.5 Vista Edit

Reemplaza `app/views/authors/edit.html.erb`:

```erb
<div class="max-w-2xl mx-auto">
  <div class="mb-6">
    <%= link_to "← Volver a autores", authors_path, class: "text-blue-600 hover:text-blue-800" %>
  </div>
  
  <div class="bg-white rounded-lg shadow-lg p-8">
    <h1 class="text-3xl font-bold text-gray-900 mb-6">Editar Autor</h1>
    <%= render "form", author: @author %>
  </div>
</div>
```

### Paso 8: Actualizar el Navbar

Edita `app/views/layouts/application.html.erb` para añadir el enlace a autores:

```erb
<div class="flex items-center space-x-4">
  <%= link_to "Libros", books_path, class: "text-gray-700 hover:text-blue-600 px-3 py-2 rounded-md" %>
  <%= link_to "Autores", authors_path, class: "text-gray-700 hover:text-blue-600 px-3 py-2 rounded-md" %>
</div>
```

### Paso 9: Probar el CRUD

```bash
# Asegúrate de que el servidor está corriendo
bin/dev
```

Abre `http://localhost:3000/authors` y prueba todas las operaciones CRUD.

## Comparación: Código Generado vs Manual

### Modelo
- **Scaffold**: Genera modelo vacío, añades validaciones manualmente
- **Manual**: Creas el modelo y añades validaciones desde el inicio

### Controlador
- **Scaffold**: Genera controlador completo con las 7 acciones
- **Manual**: Escribes cada acción manualmente

### Vistas
- **Scaffold**: Genera vistas básicas sin estilos
- **Manual**: Creas vistas personalizadas desde el inicio

### Tiempo
- **Scaffold**: 1 comando + personalización
- **Manual**: Múltiples pasos pero más control

## Modificar un Scaffold Existente

### Añadir un Campo Nuevo

Si quieres añadir un campo después de generar el scaffold:

```bash
# Generar migración para añadir campo
rails generate migration AddPhoneToAuthors phone:string

# Ejecutar migración
rails db:migrate
```

Luego actualiza:

1. **Modelo** - Añade validación si es necesario
2. **Controlador** - Añade `:phone` a `author_params`
3. **Formulario** - Añade el campo en `_form.html.erb`
4. **Vistas** - Muestra el campo en `show.html.erb` e `index.html.erb`

### Eliminar un Campo

Si generaste un campo que no necesitas:

```bash
# Generar migración para eliminar campo
rails generate migration RemoveWebsiteFromAuthors website:string

# Ejecutar migración
rails db:migrate
```

Luego actualiza las vistas y el controlador.

## Destruir un Scaffold

Si te equivocaste o quieres empezar de nuevo:

```bash
# Destruir scaffold (revierte todo)
rails destroy scaffold Author

# Revertir la migración si ya la ejecutaste
rails db:rollback
```

**¿Qué hace `destroy`?**
- Elimina todos los archivos generados
- No revierte migraciones (hazlo manualmente con `db:rollback`)

## Checklist de Verificación

- [ ] Scaffold generado correctamente
- [ ] Migración ejecutada
- [ ] Validaciones añadidas al modelo
- [ ] Controlador personalizado (mensajes en español)
- [ ] Vistas personalizadas con Tailwind
- [ ] Navbar actualizado con enlace a autores
- [ ] Puedes crear, leer, actualizar y eliminar autores
- [ ] Validaciones funcionan correctamente

## Cuándo Usar Scaffold en Proyectos Reales

### Usa Scaffold cuando:
- Necesitas un prototipo rápido
- El CRUD es simple y estándar
- Estás en fase de exploración
- Quieres generar tests automáticamente

### No uses Scaffold cuando:
- El CRUD tiene lógica compleja
- Necesitas control total del código
- Las vistas requieren mucha personalización
- Estás aprendiendo Rails (mejor manual)

## Resumen de Comandos Scaffold

```bash
# Generar scaffold completo
rails generate scaffold ModelName field:type field:type

# Destruir scaffold
rails destroy scaffold ModelName

# Generar solo el modelo
rails generate model ModelName field:type

# Generar solo el controlador
rails generate controller ControllerName action1 action2
```

## Errores Comunes

### "Table 'authors' already exists"
```bash
# Revertir la migración
rails db:rollback

# Destruir el scaffold
rails destroy scaffold Author

# Volver a generar
rails generate scaffold Author ...
```

### Scaffold generó archivos incorrectos
```bash
# Destruir y regenerar
rails destroy scaffold Author
rails generate scaffold Author name:string bio:text
```

### Cambiar tipo de campo después de generar
```bash
# Generar migración para cambiar tipo
rails generate migration ChangeAuthorBioToText

# Editar la migración manualmente
# db/migrate/XXXXX_change_author_bio_to_text.rb
def change
  change_column :authors, :bio, :text
end

# Ejecutar
rails db:migrate
```

## Próximos Pasos

¡Excelente! Ahora conoces ambas formas de crear CRUDs en Rails.

**Siguiente:** [04 - Autenticación con Devise](04-devise-authentication.md) - Añadiremos un sistema de login y registro.

## Conceptos Aprendidos

- Generador scaffold
- Diferencias entre scaffold y manual
- Personalización de código generado
- Cuándo usar cada enfoque
- Cómo destruir scaffolds
- Modificar scaffolds existentes

---

**Comandos Resumen:**
```bash
# Generar scaffold
rails generate scaffold Author name:string bio:text birth_date:date nationality:string email:string website:string

# Migrar
rails db:migrate

# Destruir scaffold (si es necesario)
rails destroy scaffold Author
rails db:rollback
```
