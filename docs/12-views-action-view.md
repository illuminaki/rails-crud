# Views y Action View en Rails - Guia Teorica Completa

Este documento explica en detalle el sistema de vistas en Rails: **ERB**, **Action View**, **Layouts**, **Partials**, **Helpers**, y **respuestas JSON**. Dominar estos conceptos te permitira crear interfaces de usuario dinamicas y bien estructuradas.

---

## Tabla de Contenidos

1. [Introduccion a las Vistas en Rails](#introduccion-a-las-vistas-en-rails)
2. [ERB - Embedded Ruby](#erb---embedded-ruby)
3. [Action View y sus Componentes](#action-view-y-sus-componentes)
4. [Layouts - Estructura Base](#layouts---estructura-base)
5. [Partials - Fragmentos Reutilizables](#partials---fragmentos-reutilizables)
6. [View Helpers - Funciones de Ayuda](#view-helpers---funciones-de-ayuda)
7. [Form Helpers - Formularios](#form-helpers---formularios)
8. [Asset Helpers - CSS, JS e Imagenes](#asset-helpers---css-js-e-imagenes)
9. [Respuestas JSON y API](#respuestas-json-y-api)
10. [Content For y Yield](#content-for-y-yield)
11. [View Components y Buenas Practicas](#view-components-y-buenas-practicas)
12. [Ejercicios Practicos](#ejercicios-practicos)

---

## Introduccion a las Vistas en Rails

En el patron MVC (Model-View-Controller), las **Vistas** son responsables de presentar los datos al usuario. En Rails, las vistas:

- Reciben datos desde los controladores a traves de variables de instancia (`@variable`)
- Generan HTML (u otros formatos como JSON, XML, PDF)
- Utilizan templates ERB por defecto
- Pueden reutilizar codigo mediante partials y helpers

### Estructura de Archivos

```
app/
  views/
    layouts/
      application.html.erb    # Layout principal
      admin.html.erb          # Layout alternativo
    books/
      index.html.erb          # Vista para books#index
      show.html.erb           # Vista para books#show
      new.html.erb            # Vista para books#new
      edit.html.erb           # Vista para books#edit
      _form.html.erb          # Partial del formulario
      _book.html.erb          # Partial de un libro
    shared/
      _navbar.html.erb        # Partial compartido
      _footer.html.erb        # Partial compartido
      _flash_messages.html.erb
```

### Convencion de Nombres

Rails sigue convenciones estrictas para encontrar las vistas:

```ruby
# app/controllers/books_controller.rb
class BooksController < ApplicationController
  def index
    @books = Book.all
    # Rails busca automaticamente: app/views/books/index.html.erb
  end
  
  def show
    @book = Book.find(params[:id])
    # Rails busca automaticamente: app/views/books/show.html.erb
  end
end
```

---

## ERB - Embedded Ruby

ERB (Embedded Ruby) es el sistema de templates por defecto en Rails. Permite incrustar codigo Ruby dentro de HTML.

### Sintaxis Basica

```erb
<%# Esto es un comentario ERB - no aparece en el HTML %>

<% # Ejecuta codigo Ruby sin mostrar resultado %>
<% @books.each do |book| %>
  ...
<% end %>

<%= # Ejecuta codigo Ruby Y muestra el resultado %>
<%= @book.title %>

<%- # Igual que <% pero elimina espacios en blanco al inicio -%>
<%# El guion al final (-%>) elimina el salto de linea %>
```

### Ejemplos Practicos

```erb
<!-- app/views/books/index.html.erb -->

<h1>Lista de Libros (<%= @books.count %>)</h1>

<% if @books.any? %>
  <div class="books-grid">
    <% @books.each do |book| %>
      <div class="book-card">
        <h2><%= book.title %></h2>
        <p class="author">Por: <%= book.author %></p>
        <p class="year">Publicado: <%= book.published_year %></p>
        
        <% if book.description.present? %>
          <p class="description"><%= truncate(book.description, length: 100) %></p>
        <% else %>
          <p class="no-description">Sin descripcion disponible</p>
        <% end %>
        
        <div class="actions">
          <%= link_to "Ver", book, class: "btn btn-primary" %>
          <%= link_to "Editar", edit_book_path(book), class: "btn btn-secondary" %>
        </div>
      </div>
    <% end %>
  </div>
<% else %>
  <div class="empty-state">
    <p>No hay libros registrados.</p>
    <%= link_to "Agregar el primero", new_book_path, class: "btn btn-primary" %>
  </div>
<% end %>
```

### Escapado de HTML (Seguridad)

Por defecto, Rails escapa todo el HTML para prevenir ataques XSS:

```erb
<% @book.title = "<script>alert('hack')</script>" %>

<!-- Esto es SEGURO - Rails escapa el HTML -->
<%= @book.title %>
<!-- Resultado: &lt;script&gt;alert('hack')&lt;/script&gt; -->

<!-- Esto es PELIGROSO - Solo usar con contenido confiable -->
<%= raw @book.description %>
<%= @book.description.html_safe %>
<%== @book.description %>
```

### Operador Ternario y Condicionales Cortos

```erb
<!-- Operador ternario -->
<div class="<%= @book.published? ? 'published' : 'draft' %>">
  <%= @book.title %>
</div>

<!-- Usando presence -->
<p><%= @book.subtitle.presence || "Sin subtitulo" %></p>

<!-- Condicional en una linea -->
<%= "Destacado" if @book.featured? %>

<!-- Usando try para evitar errores con nil -->
<p>Categoria: <%= @book.category.try(:name) || "Sin categoria" %></p>

<!-- Usando safe navigation operator (Ruby 2.3+) -->
<p>Categoria: <%= @book.category&.name || "Sin categoria" %></p>
```

---

## Action View y sus Componentes

Action View es el framework de Rails que maneja todo lo relacionado con las vistas. Incluye:

1. **Templates**: Archivos ERB, HAML, Slim, etc.
2. **Layouts**: Estructura HTML base
3. **Partials**: Fragmentos reutilizables
4. **Helpers**: Metodos auxiliares para las vistas

### El Flujo de Renderizado

```
1. Request llega al Router
2. Router dirige al Controller
3. Controller ejecuta la accion
4. Controller pasa variables (@var) a la Vista
5. Vista (ERB) se procesa
6. Layout envuelve la Vista
7. HTML final se envia al navegador
```

```ruby
# Flujo completo
class BooksController < ApplicationController
  def show
    @book = Book.find(params[:id])        # 1. Obtener datos
    @related_books = @book.related.limit(5) # 2. Datos adicionales
    # 3. Rails renderiza app/views/books/show.html.erb automaticamente
    # 4. El layout application.html.erb envuelve el contenido
  end
end
```

---

## Layouts - Estructura Base

Los layouts definen la estructura HTML comun para multiples paginas.

### Layout Principal

```erb
<!-- app/views/layouts/application.html.erb -->
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  
  <!-- SEO Tags -->
  <title><%= content_for?(:title) ? yield(:title) : "Mi Aplicacion" %></title>
  <meta name="description" content="<%= content_for?(:meta_description) ? yield(:meta_description) : 'Descripcion por defecto' %>">
  
  <!-- CSRF Token para formularios -->
  <%= csrf_meta_tags %>
  
  <!-- Content Security Policy -->
  <%= csp_meta_tag %>
  
  <!-- Stylesheets -->
  <%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>
  
  <!-- JavaScript -->
  <%= javascript_importmap_tags %>
  
  <!-- Contenido adicional en el head -->
  <%= yield :head %>
</head>

<body class="<%= controller_name %> <%= action_name %>">
  <!-- Navbar -->
  <%= render 'shared/navbar' %>
  
  <!-- Flash Messages -->
  <%= render 'shared/flash_messages' %>
  
  <!-- Contenido Principal -->
  <main class="container">
    <%= yield %>
  </main>
  
  <!-- Footer -->
  <%= render 'shared/footer' %>
  
  <!-- Scripts adicionales -->
  <%= yield :scripts %>
</body>
</html>
```

### Layouts Alternativos

```ruby
# app/controllers/admin/base_controller.rb
class Admin::BaseController < ApplicationController
  layout 'admin'  # Usa app/views/layouts/admin.html.erb
end

# app/controllers/books_controller.rb
class BooksController < ApplicationController
  layout 'application'  # Por defecto
  
  # Layout condicional
  layout :choose_layout
  
  private
  
  def choose_layout
    current_user&.admin? ? 'admin' : 'application'
  end
end

# Layout por accion
class BooksController < ApplicationController
  layout 'special', only: [:preview]
  layout 'print', only: [:print_version]
end
```

### Layout Dinamico por Accion

```ruby
class BooksController < ApplicationController
  def index
    @books = Book.all
    # Usa layout por defecto
  end
  
  def show
    @book = Book.find(params[:id])
    render layout: 'reading'  # Layout especifico
  end
  
  def print
    @book = Book.find(params[:id])
    render layout: false  # Sin layout (solo la vista)
  end
end
```

---

## Partials - Fragmentos Reutilizables

Los partials son fragmentos de vista que pueden reutilizarse. Su nombre siempre empieza con guion bajo (`_`).

### Partial Basico

```erb
<!-- app/views/books/_book.html.erb -->
<article class="book-card" id="book-<%= book.id %>">
  <h3><%= book.title %></h3>
  <p class="author"><%= book.author %></p>
  <p class="year"><%= book.published_year %></p>
  
  <div class="actions">
    <%= link_to "Ver", book_path(book), class: "btn" %>
    <%= link_to "Editar", edit_book_path(book), class: "btn" %>
    <%= button_to "Eliminar", book_path(book), method: :delete, 
        data: { turbo_confirm: "Estas seguro?" }, class: "btn btn-danger" %>
  </div>
</article>
```

### Renderizar Partials

```erb
<!-- Renderizar un partial -->
<%= render 'book', book: @book %>

<!-- Renderizar una coleccion (automatico) -->
<%= render @books %>
<!-- Equivale a: render partial: 'book', collection: @books -->

<!-- Renderizar coleccion con opciones -->
<%= render partial: 'book', collection: @books, spacer_template: 'book_spacer' %>

<!-- Partial de otro directorio -->
<%= render 'shared/sidebar' %>
<%= render partial: 'admin/users/user_row', locals: { user: @user } %>
```

### Variables Locales en Partials

```erb
<!-- Pasar variables locales -->
<%= render 'book_card', book: @book, show_actions: true, highlight: false %>

<!-- app/views/books/_book_card.html.erb -->
<article class="book-card <%= 'highlighted' if local_assigns[:highlight] %>">
  <h3><%= book.title %></h3>
  
  <% if local_assigns.fetch(:show_actions, true) %>
    <div class="actions">
      <%= link_to "Ver", book %>
    </div>
  <% end %>
</article>
```

### Partial con Colecciones

```erb
<!-- Forma larga -->
<% @books.each do |book| %>
  <%= render 'book', book: book %>
<% end %>

<!-- Forma corta (recomendada) - Rails infiere el partial -->
<%= render @books %>

<!-- Con variable local personalizada -->
<%= render partial: 'book', collection: @books, as: :item %>

<!-- Con contador -->
<%= render partial: 'book', collection: @books, as: :book, cached: true %>

<!-- app/views/books/_book.html.erb -->
<div class="book">
  <span class="number"><%= book_counter + 1 %>.</span>
  <%= book.title %>
</div>
```

### Partial con Layout

```erb
<!-- app/views/books/_card_wrapper.html.erb -->
<div class="card shadow-sm">
  <div class="card-body">
    <%= yield %>
  </div>
</div>

<!-- Usar el wrapper -->
<%= render layout: 'card_wrapper' do %>
  <h3><%= @book.title %></h3>
  <p><%= @book.description %></p>
<% end %>
```

### Partial para Formularios (Patron Comun)

```erb
<!-- app/views/books/new.html.erb -->
<h1>Nuevo Libro</h1>
<%= render 'form', book: @book %>

<!-- app/views/books/edit.html.erb -->
<h1>Editar: <%= @book.title %></h1>
<%= render 'form', book: @book %>

<!-- app/views/books/_form.html.erb -->
<%= form_with model: book, local: true, class: "book-form" do |f| %>
  <% if book.errors.any? %>
    <div class="alert alert-danger">
      <h4><%= pluralize(book.errors.count, "error") %> impidieron guardar:</h4>
      <ul>
        <% book.errors.full_messages.each do |message| %>
          <li><%= message %></li>
        <% end %>
      </ul>
    </div>
  <% end %>

  <div class="form-group">
    <%= f.label :title, "Titulo" %>
    <%= f.text_field :title, class: "form-control", required: true %>
  </div>

  <div class="form-group">
    <%= f.label :author, "Autor" %>
    <%= f.text_field :author, class: "form-control" %>
  </div>

  <div class="form-group">
    <%= f.label :description, "Descripcion" %>
    <%= f.text_area :description, class: "form-control", rows: 5 %>
  </div>

  <div class="form-actions">
    <%= f.submit book.persisted? ? "Actualizar" : "Crear", class: "btn btn-primary" %>
    <%= link_to "Cancelar", books_path, class: "btn btn-secondary" %>
  </div>
<% end %>
```

---

## View Helpers - Funciones de Ayuda

Los helpers son metodos disponibles en las vistas para simplificar tareas comunes.

### Helpers de Texto

```erb
<!-- Truncar texto -->
<%= truncate(@book.description, length: 100) %>
<%= truncate(@book.description, length: 100, separator: ' ', omission: '... (continuar)') %>

<!-- Resaltar texto -->
<%= highlight(@book.description, 'Rails') %>
<!-- Resultado: "Aprender <mark>Rails</mark> es genial" -->

<!-- Extraer fragmento -->
<%= excerpt(@book.description, 'Rails', radius: 15) %>
<!-- Resultado: "...ro Aprender Rails es genial..." -->

<!-- Pluralizar -->
<%= pluralize(@books.count, 'libro') %>
<!-- "1 libro" o "5 libros" -->

<!-- Palabras en titulo -->
<%= @book.title.titleize %>

<!-- Simple format (convierte saltos de linea en <br> y parrafos en <p>) -->
<%= simple_format(@book.description) %>

<!-- Sanitizar HTML (permitir solo tags seguros) -->
<%= sanitize(@book.html_content, tags: %w(p br strong em a), attributes: %w(href)) %>
```

### Helpers de Numeros

```erb
<!-- Formato de numero -->
<%= number_with_delimiter(1234567) %>
<!-- "1,234,567" -->

<%= number_with_precision(3.14159, precision: 2) %>
<!-- "3.14" -->

<!-- Moneda -->
<%= number_to_currency(29.99) %>
<!-- "$29.99" -->

<%= number_to_currency(29.99, unit: "COP ", precision: 0, delimiter: ".") %>
<!-- "COP 30" -->

<!-- Porcentaje -->
<%= number_to_percentage(75.5, precision: 1) %>
<!-- "75.5%" -->

<!-- Tamano de archivo -->
<%= number_to_human_size(1234567890) %>
<!-- "1.15 GB" -->

<!-- Numero legible -->
<%= number_to_human(1234567890) %>
<!-- "1.23 Billion" -->

<!-- Telefono -->
<%= number_to_phone(5551234567, area_code: true) %>
<!-- "(555) 123-4567" -->
```

### Helpers de Fecha y Tiempo

```erb
<!-- Distancia de tiempo -->
<%= time_ago_in_words(@book.created_at) %>
<!-- "hace 3 dias" -->

<%= distance_of_time_in_words(Time.current, @book.published_at) %>
<!-- "alrededor de 2 meses" -->

<!-- Formatos de fecha -->
<%= @book.created_at.strftime("%d/%m/%Y") %>
<!-- "21/01/2024" -->

<%= @book.created_at.strftime("%B %d, %Y") %>
<!-- "January 21, 2024" -->

<!-- Con I18n (internacionalizacion) -->
<%= l(@book.created_at, format: :long) %>
<%= l(@book.created_at, format: :short) %>

<!-- Helper personalizado -->
<%= @book.created_at.to_formatted_s(:db) %>
<!-- "2024-01-21 15:30:45" -->
```

### Helpers de URL y Links

```erb
<!-- Links basicos -->
<%= link_to "Ver libro", @book %>
<%= link_to "Ver libro", book_path(@book) %>
<%= link_to @book.title, @book, class: "book-link", id: "book-#{@book.id}" %>

<!-- Link con bloque -->
<%= link_to @book, class: "book-card" do %>
  <h3><%= @book.title %></h3>
  <p><%= @book.author %></p>
<% end %>

<!-- Link condicional -->
<%= link_to_if(current_user&.admin?, "Administrar", admin_path) %>
<%= link_to_unless(@book.new_record?, "Ver", @book) { "Guardar primero" } %>

<!-- Boton (para acciones POST/DELETE) -->
<%= button_to "Eliminar", @book, method: :delete, 
    data: { turbo_confirm: "Seguro?" }, class: "btn btn-danger" %>

<!-- Mail to -->
<%= mail_to "contacto@ejemplo.com", "Enviar email" %>
<%= mail_to "contacto@ejemplo.com", "Contactar", 
    subject: "Consulta", body: "Hola..." %>

<!-- URL absoluta -->
<%= link_to "Inicio", root_url %>

<!-- URL externa -->
<%= link_to "Google", "https://google.com", target: "_blank", rel: "noopener" %>
```

---

## Form Helpers - Formularios

Rails provee helpers poderosos para crear formularios.

### form_with (Rails 5.1+)

```erb
<!-- Formulario para un modelo -->
<%= form_with model: @book do |f| %>
  <%= f.label :title %>
  <%= f.text_field :title %>
  
  <%= f.submit %>
<% end %>

<!-- Genera (para nuevo registro): -->
<form action="/books" method="post" data-remote="true">
  <input type="hidden" name="authenticity_token" value="...">
  <label for="book_title">Title</label>
  <input type="text" name="book[title]" id="book_title">
  <input type="submit" value="Create Book">
</form>

<!-- Genera (para edicion): -->
<form action="/books/1" method="post" data-remote="true">
  <input type="hidden" name="_method" value="patch">
  <!-- ... -->
</form>
```

### Tipos de Campos

```erb
<%= form_with model: @book, local: true do |f| %>
  <!-- Texto -->
  <%= f.text_field :title, class: "form-control", placeholder: "Titulo del libro" %>
  
  <!-- Area de texto -->
  <%= f.text_area :description, rows: 5, class: "form-control" %>
  
  <!-- Email -->
  <%= f.email_field :author_email, class: "form-control" %>
  
  <!-- Password -->
  <%= f.password_field :secret_code %>
  
  <!-- Numero -->
  <%= f.number_field :published_year, min: 1900, max: 2030, step: 1 %>
  
  <!-- Rango -->
  <%= f.range_field :rating, min: 1, max: 5 %>
  
  <!-- Fecha -->
  <%= f.date_field :published_at %>
  <%= f.datetime_local_field :event_at %>
  <%= f.time_field :start_time %>
  
  <!-- Checkbox -->
  <%= f.check_box :featured %>
  <%= f.label :featured, "Libro destacado" %>
  
  <!-- Radio buttons -->
  <div class="radio-group">
    <%= f.radio_button :status, 'draft' %>
    <%= f.label :status_draft, "Borrador" %>
    
    <%= f.radio_button :status, 'published' %>
    <%= f.label :status_published, "Publicado" %>
  </div>
  
  <!-- Select -->
  <%= f.select :category_id, Category.all.map { |c| [c.name, c.id] }, 
      { include_blank: "Seleccionar categoria" }, 
      { class: "form-select" } %>
  
  <!-- Select con optgroups -->
  <%= f.grouped_collection_select :category_id, 
      Category.active, :subcategories, :name, :id, :name,
      { include_blank: true }, { class: "form-select" } %>
  
  <!-- Collection select -->
  <%= f.collection_select :category_id, Category.all, :id, :name,
      { prompt: "Selecciona..." }, { class: "form-select" } %>
  
  <!-- Select multiple -->
  <%= f.collection_check_boxes :category_ids, Category.all, :id, :name do |b| %>
    <div class="form-check">
      <%= b.check_box class: "form-check-input" %>
      <%= b.label class: "form-check-label" %>
    </div>
  <% end %>
  
  <!-- Archivo -->
  <%= f.file_field :cover_image, accept: "image/*" %>
  
  <!-- Hidden -->
  <%= f.hidden_field :user_id, value: current_user.id %>
  
  <!-- Color -->
  <%= f.color_field :theme_color %>
  
  <!-- URL -->
  <%= f.url_field :website %>
  
  <!-- Telefono -->
  <%= f.telephone_field :phone %>
  
  <!-- Busqueda -->
  <%= f.search_field :query, placeholder: "Buscar..." %>
  
  <%= f.submit "Guardar", class: "btn btn-primary" %>
<% end %>
```

### Formularios Anidados (Nested Attributes)

```ruby
# app/models/book.rb
class Book < ApplicationRecord
  has_many :chapters, dependent: :destroy
  accepts_nested_attributes_for :chapters, 
    allow_destroy: true,
    reject_if: :all_blank
end
```

```erb
<%= form_with model: @book do |f| %>
  <%= f.text_field :title %>
  
  <h3>Capitulos</h3>
  <%= f.fields_for :chapters do |chapter_form| %>
    <div class="chapter-fields">
      <%= chapter_form.text_field :title, placeholder: "Titulo del capitulo" %>
      <%= chapter_form.number_field :order, min: 1 %>
      <%= chapter_form.check_box :_destroy %>
      <%= chapter_form.label :_destroy, "Eliminar" %>
    </div>
  <% end %>
  
  <%= f.submit %>
<% end %>
```

### Formularios sin Modelo

```erb
<!-- Para busquedas o filtros -->
<%= form_with url: search_books_path, method: :get, local: true do |f| %>
  <%= f.text_field :query, placeholder: "Buscar libros..." %>
  <%= f.select :category, options_for_select(Category.pluck(:name, :id)) %>
  <%= f.submit "Buscar" %>
<% end %>

<!-- Con form_tag (alternativa) -->
<%= form_tag search_path, method: :get do %>
  <%= text_field_tag :q, params[:q] %>
  <%= submit_tag "Buscar" %>
<% end %>
```

---

## Asset Helpers - CSS, JS e Imagenes

### Imagenes

```erb
<!-- Imagen de assets -->
<%= image_tag "logo.png", alt: "Logo", class: "logo" %>
<%= image_tag "icons/arrow.svg", size: "24x24" %>

<!-- Imagen con dimensiones -->
<%= image_tag "book-cover.jpg", width: 200, height: 300, alt: @book.title %>

<!-- Imagen externa -->
<%= image_tag "https://example.com/image.jpg", alt: "Externa" %>

<!-- Active Storage -->
<%= image_tag @book.cover_image, class: "cover" if @book.cover_image.attached? %>

<!-- Con variante (redimensionar) -->
<%= image_tag @book.cover_image.variant(resize_to_limit: [300, 400]) %>

<!-- Imagen con fallback -->
<%= image_tag(@book.cover_image.attached? ? @book.cover_image : "default-cover.png") %>
```

### Stylesheets y JavaScript

```erb
<!-- En el head del layout -->
<%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>
<%= stylesheet_link_tag "custom", media: "all" %>

<!-- JavaScript -->
<%= javascript_importmap_tags %>
<!-- O con Bundling -->
<%= javascript_include_tag "application", "data-turbo-track": "reload", defer: true %>

<!-- Inline styles/scripts (evitar si es posible) -->
<%= content_tag :style do %>
  .custom-class { color: red; }
<% end %>

<!-- Favicon -->
<%= favicon_link_tag "favicon.ico" %>

<!-- Preload -->
<%= preload_link_tag "font.woff2", as: "font", type: "font/woff2", crossorigin: "anonymous" %>
```

### Path Helpers

```erb
<!-- Path a assets -->
<%= asset_path "logo.png" %>
<!-- "/assets/logo-abc123.png" -->

<%= image_path "icons/arrow.svg" %>
<%= stylesheet_path "custom" %>
<%= javascript_path "application" %>
<%= font_path "custom-font.woff2" %>

<!-- URL completa -->
<%= asset_url "logo.png" %>
<!-- "https://example.com/assets/logo-abc123.png" -->
```

---

## Respuestas JSON y API

Rails facilita la creacion de APIs JSON.

### Respond To

```ruby
# app/controllers/books_controller.rb
class BooksController < ApplicationController
  def index
    @books = Book.all
    
    respond_to do |format|
      format.html # Renderiza index.html.erb
      format.json { render json: @books }
      format.xml { render xml: @books }
      format.csv { send_data @books.to_csv, filename: "books.csv" }
    end
  end
  
  def show
    @book = Book.find(params[:id])
    
    respond_to do |format|
      format.html
      format.json { render json: @book }
    end
  end
end
```

### Vistas JSON con JBuilder

```ruby
# Gemfile
gem 'jbuilder'
```

```ruby
# app/views/books/index.json.jbuilder
json.books @books do |book|
  json.id book.id
  json.title book.title
  json.author book.author
  json.published_year book.published_year
  json.url book_url(book, format: :json)
end

json.meta do
  json.total @books.count
  json.page params[:page] || 1
end
```

```ruby
# app/views/books/show.json.jbuilder
json.book do
  json.extract! @book, :id, :title, :author, :description, :published_year
  
  json.categories @book.categories do |category|
    json.extract! category, :id, :name
  end
  
  json.created_at @book.created_at.iso8601
  json.updated_at @book.updated_at.iso8601
  
  json.links do
    json.self book_url(@book, format: :json)
    json.edit edit_book_url(@book)
    json.categories book_categories_url(@book, format: :json)
  end
end
```

### Renderizar JSON Directamente

```ruby
class Api::BooksController < ApplicationController
  def index
    @books = Book.all
    
    render json: {
      books: @books.map { |book| serialize_book(book) },
      meta: { total: @books.count }
    }
  end
  
  def show
    @book = Book.find(params[:id])
    render json: serialize_book(@book)
  end
  
  def create
    @book = Book.new(book_params)
    
    if @book.save
      render json: serialize_book(@book), status: :created
    else
      render json: { errors: @book.errors.full_messages }, status: :unprocessable_entity
    end
  end
  
  private
  
  def serialize_book(book)
    {
      id: book.id,
      title: book.title,
      author: book.author,
      published_year: book.published_year,
      categories: book.categories.pluck(:name)
    }
  end
end
```

### Active Model Serializers (Alternativa)

```ruby
# Gemfile
gem 'active_model_serializers'
```

```ruby
# app/serializers/book_serializer.rb
class BookSerializer < ActiveModel::Serializer
  attributes :id, :title, :author, :published_year, :created_at
  
  has_many :categories
  belongs_to :user
  
  def created_at
    object.created_at.iso8601
  end
end

# app/serializers/category_serializer.rb
class CategorySerializer < ActiveModel::Serializer
  attributes :id, :name
end
```

```ruby
# El controlador automaticamente usa el serializer
class BooksController < ApplicationController
  def show
    @book = Book.find(params[:id])
    render json: @book  # Usa BookSerializer automaticamente
  end
end
```

---

## Content For y Yield

`content_for` y `yield` permiten insertar contenido desde las vistas en el layout.

### Uso Basico

```erb
<!-- app/views/layouts/application.html.erb -->
<!DOCTYPE html>
<html>
<head>
  <title><%= yield :title %></title>
  <%= yield :head %>
</head>
<body>
  <%= yield %>
  <%= yield :scripts %>
</body>
</html>
```

```erb
<!-- app/views/books/show.html.erb -->
<% content_for :title do %>
  <%= @book.title %> | Mi Aplicacion
<% end %>

<% content_for :head do %>
  <meta property="og:title" content="<%= @book.title %>">
  <meta property="og:description" content="<%= @book.description %>">
<% end %>

<h1><%= @book.title %></h1>
<p><%= @book.description %></p>

<% content_for :scripts do %>
  <script>
    console.log("Pagina del libro cargada");
  </script>
<% end %>
```

### Content For Condicional

```erb
<!-- En el layout -->
<% if content_for?(:sidebar) %>
  <aside class="sidebar">
    <%= yield :sidebar %>
  </aside>
<% end %>

<!-- En la vista -->
<% content_for :sidebar do %>
  <div class="related-books">
    <h3>Libros relacionados</h3>
    <%= render @related_books %>
  </div>
<% end %>
```

### Pasar Valores por Defecto

```erb
<!-- Helper para titulo con default -->
<title><%= content_for?(:title) ? yield(:title) : "Mi App" %></title>

<!-- O usando provide (no acumula, reemplaza) -->
<% provide :title, @book.title %>
```

---

## View Components y Buenas Practicas

### Helpers Personalizados

```ruby
# app/helpers/books_helper.rb
module BooksHelper
  def book_status_badge(book)
    status_classes = {
      'published' => 'badge-success',
      'draft' => 'badge-warning',
      'archived' => 'badge-secondary'
    }
    
    content_tag :span, book.status.humanize, 
      class: "badge #{status_classes[book.status]}"
  end
  
  def book_cover_or_placeholder(book, options = {})
    if book.cover_image.attached?
      image_tag book.cover_image.variant(resize_to_limit: [300, 400]), options
    else
      image_tag "placeholder-book.png", options.merge(alt: "Sin portada")
    end
  end
  
  def format_book_price(book)
    if book.price.present? && book.price > 0
      number_to_currency(book.price)
    else
      content_tag :span, "Gratis", class: "price-free"
    end
  end
  
  def book_reading_time(book)
    return unless book.word_count.present?
    
    minutes = (book.word_count / 200.0).ceil
    "#{pluralize(minutes, 'minuto')} de lectura"
  end
end
```

```erb
<!-- Uso en las vistas -->
<div class="book">
  <%= book_cover_or_placeholder(@book, class: "cover") %>
  <h2><%= @book.title %></h2>
  <%= book_status_badge(@book) %>
  <p class="price"><%= format_book_price(@book) %></p>
  <small><%= book_reading_time(@book) %></small>
</div>
```

### Application Helper

```ruby
# app/helpers/application_helper.rb
module ApplicationHelper
  # Formatear booleanos
  def format_boolean(value)
    value ? content_tag(:span, "Si", class: "text-success") : 
            content_tag(:span, "No", class: "text-muted")
  end
  
  # Fecha relativa o absoluta segun antiguedad
  def smart_date(date)
    return "N/A" unless date
    
    if date > 7.days.ago
      time_ago_in_words(date) + " atras"
    else
      l(date, format: :short)
    end
  end
  
  # Clase activa para navegacion
  def nav_link_class(path)
    current_page?(path) ? "nav-link active" : "nav-link"
  end
  
  # Avatar con iniciales
  def avatar_for(user, size: 40)
    if user.avatar.attached?
      image_tag user.avatar.variant(resize_to_fill: [size, size]), 
        class: "avatar", alt: user.name
    else
      initials = user.name.split.map(&:first).join.upcase[0..1]
      content_tag :div, initials, 
        class: "avatar avatar-initials", 
        style: "width: #{size}px; height: #{size}px;"
    end
  end
  
  # Meta tags SEO
  def meta_tag(name, content)
    tag.meta name: name, content: content
  end
  
  def og_meta_tags(title:, description:, image: nil, type: "website")
    safe_join([
      tag.meta(property: "og:type", content: type),
      tag.meta(property: "og:title", content: title),
      tag.meta(property: "og:description", content: description),
      (tag.meta(property: "og:image", content: image) if image)
    ].compact)
  end
end
```

### Decorators / Presenters (Patron Avanzado)

```ruby
# app/decorators/book_decorator.rb
class BookDecorator < SimpleDelegator
  include ActionView::Helpers::NumberHelper
  include ActionView::Helpers::DateHelper
  
  def initialize(book, view_context = nil)
    super(book)
    @view = view_context
  end
  
  def formatted_price
    price.present? ? number_to_currency(price) : "Gratis"
  end
  
  def published_date
    published_at&.strftime("%B %Y") || "Sin publicar"
  end
  
  def status_label
    case status
    when 'published' then "Publicado"
    when 'draft' then "Borrador"
    when 'archived' then "Archivado"
    else status&.humanize
    end
  end
  
  def category_names
    categories.map(&:name).join(", ").presence || "Sin categorias"
  end
  
  def summary(length = 150)
    if description.present?
      description.truncate(length)
    else
      "Sin descripcion disponible."
    end
  end
  
  def cover_image_url(size = :medium)
    sizes = { small: [100, 150], medium: [200, 300], large: [400, 600] }
    if cover.attached?
      Rails.application.routes.url_helpers.rails_blob_url(
        cover.variant(resize_to_limit: sizes[size])
      )
    else
      "/images/default-cover.png"
    end
  end
end
```

```ruby
# En el controlador
def show
  @book = BookDecorator.new(Book.find(params[:id]), view_context)
end
```

```erb
<!-- En la vista -->
<div class="book-details">
  <img src="<%= @book.cover_image_url(:large) %>" alt="<%= @book.title %>">
  <h1><%= @book.title %></h1>
  <p class="status"><%= @book.status_label %></p>
  <p class="price"><%= @book.formatted_price %></p>
  <p class="published"><%= @book.published_date %></p>
  <p class="categories"><%= @book.category_names %></p>
  <p class="summary"><%= @book.summary %></p>
</div>
```

---

## Ejercicios Practicos

### Ejercicio 1: Crear un Partial Reutilizable para Cards

Crea un partial `_card.html.erb` que pueda usarse para diferentes tipos de contenido.

```erb
<!-- app/views/shared/_card.html.erb -->
<div class="card <%= local_assigns[:card_class] %>" id="<%= local_assigns[:card_id] %>">
  <% if local_assigns[:image] %>
    <img src="<%= image %>" class="card-img-top" alt="<%= local_assigns[:image_alt] || '' %>">
  <% end %>
  
  <div class="card-body">
    <% if local_assigns[:title] %>
      <h5 class="card-title"><%= title %></h5>
    <% end %>
    
    <% if local_assigns[:subtitle] %>
      <h6 class="card-subtitle text-muted"><%= subtitle %></h6>
    <% end %>
    
    <div class="card-content">
      <%= yield %>
    </div>
  </div>
  
  <% if local_assigns[:footer] %>
    <div class="card-footer">
      <%= footer %>
    </div>
  <% end %>
</div>
```

```erb
<!-- Uso -->
<%= render layout: 'shared/card', locals: { 
  title: @book.title, 
  subtitle: @book.author,
  image: url_for(@book.cover),
  card_class: 'book-card'
} do %>
  <p><%= @book.description %></p>
  <%= link_to "Leer mas", @book, class: "btn btn-primary" %>
<% end %>
```

### Ejercicio 2: Helper para Tabla Responsive

Crea un helper que genere tablas con formato responsive.

```ruby
# app/helpers/table_helper.rb
module TableHelper
  def responsive_table(collection, columns, options = {})
    return empty_table_message(options[:empty_message]) if collection.empty?
    
    content_tag :div, class: "table-responsive" do
      content_tag :table, class: "table #{options[:table_class]}" do
        safe_join([
          table_header(columns),
          table_body(collection, columns, options)
        ])
      end
    end
  end
  
  private
  
  def table_header(columns)
    content_tag :thead do
      content_tag :tr do
        safe_join(columns.map { |col| content_tag :th, col[:label] })
      end
    end
  end
  
  def table_body(collection, columns, options)
    content_tag :tbody do
      safe_join(collection.map do |item|
        content_tag :tr, id: "#{item.class.name.underscore}-#{item.id}" do
          safe_join(columns.map do |col|
            value = col[:value].respond_to?(:call) ? col[:value].call(item) : item.send(col[:value])
            content_tag :td, value, class: col[:class]
          end)
        end
      end)
    end
  end
  
  def empty_table_message(message)
    content_tag :div, message || "No hay datos para mostrar", class: "empty-state"
  end
end
```

```erb
<!-- Uso -->
<%= responsive_table @books, [
  { label: "Titulo", value: :title },
  { label: "Autor", value: :author },
  { label: "Ano", value: :published_year },
  { label: "Estado", value: ->(book) { book_status_badge(book) } },
  { label: "Acciones", value: ->(book) { link_to("Ver", book) } }
], table_class: "table-striped", empty_message: "No hay libros registrados" %>
```

### Ejercicio 3: Sistema de Flash Messages Completo

```erb
<!-- app/views/shared/_flash_messages.html.erb -->
<div id="flash-messages" class="flash-container">
  <% flash.each do |type, message| %>
    <% alert_class = flash_class(type) %>
    <div class="alert <%= alert_class %> alert-dismissible fade show" role="alert" 
         data-controller="flash" data-flash-delay-value="5000">
      <div class="alert-content">
        <%= flash_icon(type) %>
        <span class="alert-message"><%= message %></span>
      </div>
      <button type="button" class="btn-close" data-bs-dismiss="alert" 
              aria-label="Cerrar"></button>
    </div>
  <% end %>
</div>
```

```ruby
# app/helpers/flash_helper.rb
module FlashHelper
  FLASH_TYPES = {
    notice: { class: 'alert-success', icon: 'check-circle' },
    success: { class: 'alert-success', icon: 'check-circle' },
    alert: { class: 'alert-danger', icon: 'exclamation-circle' },
    error: { class: 'alert-danger', icon: 'x-circle' },
    warning: { class: 'alert-warning', icon: 'exclamation-triangle' },
    info: { class: 'alert-info', icon: 'info-circle' }
  }.freeze
  
  def flash_class(type)
    FLASH_TYPES.dig(type.to_sym, :class) || 'alert-info'
  end
  
  def flash_icon(type)
    icon = FLASH_TYPES.dig(type.to_sym, :icon) || 'info-circle'
    content_tag :svg, class: "alert-icon", xmlns: "http://www.w3.org/2000/svg" do
      tag.use href: "#icon-#{icon}"
    end
  end
end
```

### Ejercicio 4: Vista con Filtros y Busqueda

```erb
<!-- app/views/books/index.html.erb -->
<div class="page-header">
  <h1>Catalogo de Libros</h1>
  <div class="page-actions">
    <%= link_to "Nuevo Libro", new_book_path, class: "btn btn-primary" %>
  </div>
</div>

<!-- Filtros -->
<div class="filters-section">
  <%= form_with url: books_path, method: :get, local: true, class: "filters-form" do |f| %>
    <div class="filter-group">
      <%= f.search_field :search, 
          value: params[:search], 
          placeholder: "Buscar por titulo o autor...",
          class: "form-control" %>
    </div>
    
    <div class="filter-group">
      <%= f.select :category, 
          options_for_select(Category.pluck(:name, :id), params[:category]),
          { include_blank: "Todas las categorias" },
          { class: "form-select" } %>
    </div>
    
    <div class="filter-group">
      <%= f.select :year,
          options_for_select((2000..Date.current.year).to_a.reverse, params[:year]),
          { include_blank: "Todos los anos" },
          { class: "form-select" } %>
    </div>
    
    <div class="filter-group">
      <%= f.select :status,
          options_for_select([["Publicados", "published"], ["Borradores", "draft"]], params[:status]),
          { include_blank: "Todos los estados" },
          { class: "form-select" } %>
    </div>
    
    <div class="filter-actions">
      <%= f.submit "Filtrar", class: "btn btn-secondary" %>
      <%= link_to "Limpiar", books_path, class: "btn btn-outline-secondary" %>
    </div>
  <% end %>
</div>

<!-- Resultados -->
<div class="results-info">
  <p>
    Mostrando <%= @books.count %> de <%= @total_count %> libros
    <% if params[:search].present? %>
      para "<strong><%= params[:search] %></strong>"
    <% end %>
  </p>
</div>

<!-- Lista de libros -->
<% if @books.any? %>
  <div class="books-grid">
    <%= render @books %>
  </div>
  
  <!-- Paginacion -->
  <div class="pagination-wrapper">
    <%= paginate @books %>
  </div>
<% else %>
  <div class="empty-state">
    <div class="empty-state-icon">
      <!-- Icono SVG -->
    </div>
    <h3>No se encontraron libros</h3>
    <p>Intenta ajustar los filtros o crear un nuevo libro.</p>
    <%= link_to "Crear libro", new_book_path, class: "btn btn-primary" %>
  </div>
<% end %>
```

### Ejercicio 5: API JSON Completa

```ruby
# config/routes.rb
Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      resources :books, only: [:index, :show, :create, :update, :destroy]
    end
  end
end
```

```ruby
# app/controllers/api/v1/books_controller.rb
module Api
  module V1
    class BooksController < ApplicationController
      skip_before_action :verify_authenticity_token
      before_action :set_book, only: [:show, :update, :destroy]
      
      def index
        @books = Book.includes(:categories)
        @books = @books.search(params[:q]) if params[:q].present?
        @books = @books.page(params[:page]).per(params[:per_page] || 20)
        
        render json: {
          books: @books.map { |b| serialize_book(b) },
          meta: pagination_meta(@books)
        }
      end
      
      def show
        render json: { book: serialize_book(@book, full: true) }
      end
      
      def create
        @book = Book.new(book_params)
        
        if @book.save
          render json: { book: serialize_book(@book) }, status: :created
        else
          render json: { errors: @book.errors.full_messages }, 
                 status: :unprocessable_entity
        end
      end
      
      def update
        if @book.update(book_params)
          render json: { book: serialize_book(@book) }
        else
          render json: { errors: @book.errors.full_messages }, 
                 status: :unprocessable_entity
        end
      end
      
      def destroy
        @book.destroy
        head :no_content
      end
      
      private
      
      def set_book
        @book = Book.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Libro no encontrado" }, status: :not_found
      end
      
      def book_params
        params.require(:book).permit(:title, :author, :description, 
                                      :published_year, :status, category_ids: [])
      end
      
      def serialize_book(book, full: false)
        data = {
          id: book.id,
          title: book.title,
          author: book.author,
          published_year: book.published_year,
          status: book.status,
          categories: book.categories.map { |c| { id: c.id, name: c.name } },
          created_at: book.created_at.iso8601,
          url: api_v1_book_url(book)
        }
        
        if full
          data.merge!(
            description: book.description,
            updated_at: book.updated_at.iso8601
          )
        end
        
        data
      end
      
      def pagination_meta(collection)
        {
          current_page: collection.current_page,
          total_pages: collection.total_pages,
          total_count: collection.total_count,
          per_page: collection.limit_value
        }
      end
    end
  end
end
```

---

## Resumen de Buenas Practicas

### Vistas

1. **Mantener las vistas simples**: La logica compleja debe estar en helpers, decorators o el modelo
2. **Usar partials**: Para codigo reutilizable y mantener las vistas limpias
3. **Nombres descriptivos**: `_book_card.html.erb` mejor que `_bc.html.erb`
4. **Evitar queries en vistas**: Cargar todos los datos necesarios en el controlador

### Helpers

1. **Un helper por contexto**: `BooksHelper` para logica de libros
2. **Metodos pequenos y enfocados**: Cada helper hace una cosa bien
3. **Usar `content_tag`**: En lugar de concatenar strings HTML
4. **Testear los helpers**: Son faciles de testear unitariamente

### JSON/API

1. **Versionamiento**: `/api/v1/` para facilitar cambios futuros
2. **Serializers consistentes**: Usar el mismo formato en toda la API
3. **Incluir metadatos**: Paginacion, totales, timestamps
4. **Manejo de errores**: Respuestas claras con codigos HTTP apropiados

### Rendimiento

1. **Eager loading**: Evitar N+1 queries con `includes()`
2. **Caching**: Usar `cache` para fragmentos estaticos
3. **Turbo/Hotwire**: Para actualizaciones parciales sin recargar
4. **Assets optimizados**: Comprimir imagenes y minificar CSS/JS

---

## Referencias

- [Rails Guides - Layouts and Rendering](https://guides.rubyonrails.org/layouts_and_rendering.html)
- [Rails Guides - Action View Overview](https://guides.rubyonrails.org/action_view_overview.html)
- [Rails Guides - Form Helpers](https://guides.rubyonrails.org/form_helpers.html)
- [Rails API - ActionView::Helpers](https://api.rubyonrails.org/classes/ActionView/Helpers.html)
- [JBuilder](https://github.com/rails/jbuilder)
