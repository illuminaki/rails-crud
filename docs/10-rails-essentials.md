# 10 - Temas Esenciales de Rails

## ¿Qué vamos a aprender?

Este capítulo cubre temas fundamentales que todo desarrollador Rails debe conocer:

- Active Record: Consultas y Scopes
- Callbacks del Modelo
- Migraciones Avanzadas
- Helpers y Presenters
- Servicios (Service Objects)
- Jobs en Background
- Internacionalización (I18n)
- Seguridad en Rails
- Testing Básico
- Tips de Debugging

## Active Record: Consultas

### Consultas Básicas

```ruby
# Encontrar por ID
Book.find(1)                    # Lanza error si no existe
Book.find_by(id: 1)             # Retorna nil si no existe

# Encontrar por atributos
Book.find_by(title: 'Rails')    # Primer match o nil
Book.find_by!(title: 'Rails')   # Primer match o error

# Todos los registros
Book.all                        # ActiveRecord::Relation

# Primero y último
Book.first                      # ORDER BY id ASC LIMIT 1
Book.last                       # ORDER BY id DESC LIMIT 1
Book.first(5)                   # Primeros 5

# Contar
Book.count
Book.where(published: true).count
```

### Condiciones con where

```ruby
# Igualdad
Book.where(author_id: 1)
Book.where(status: 'published', featured: true)

# Con hash
Book.where(author: author)  # Usa la asociación

# Con string (¡cuidado con SQL injection!)
Book.where("title = ?", params[:title])
Book.where("title LIKE ?", "%#{params[:search]}%")

# Con named placeholders
Book.where("title = :title AND author_id = :author", 
           title: 'Rails', author: 1)

# Rangos
Book.where(published_at: 1.week.ago..Time.current)
Book.where(pages: 100..500)

# Arrays (IN)
Book.where(status: ['draft', 'review', 'published'])
Book.where(author_id: [1, 2, 3])

# NOT
Book.where.not(status: 'archived')
Book.where.not(author_id: nil)

# OR
Book.where(featured: true).or(Book.where(bestseller: true))

# NULL
Book.where(deleted_at: nil)       # IS NULL
Book.where.not(deleted_at: nil)   # IS NOT NULL
```

### Ordenamiento y Límites

```ruby
# Ordenar
Book.order(:title)                    # ASC por defecto
Book.order(title: :asc)
Book.order(created_at: :desc)
Book.order(:author_id, created_at: :desc)  # Múltiples

# Limitar
Book.limit(10)
Book.offset(20).limit(10)   # Paginación manual

# Obtener específicos
Book.first(5)
Book.last(3)
Book.take(10)   # Sin orden específico
```

### Selección y Agrupación

```ruby
# Seleccionar columnas específicas
Book.select(:id, :title, :author_id)
Book.select("id, title, COUNT(*) as book_count")

# Valores únicos
Book.distinct.pluck(:author_id)
Author.joins(:books).distinct

# Agrupar
Book.group(:status).count
# => { "draft" => 5, "published" => 20 }

Book.group(:author_id).sum(:pages)
# => { 1 => 1500, 2 => 3200 }

# Having
Book.group(:author_id).having("COUNT(*) > 5").count
```

### Joins y Includes

```ruby
# INNER JOIN
Book.joins(:author).where(authors: { nationality: 'Colombia' })

# LEFT OUTER JOIN
Book.left_joins(:reviews).where(reviews: { id: nil })  # Sin reviews

# Eager Loading (evita N+1)
# includes decide la estrategia
Book.includes(:author, :reviews).limit(10)

# Preload (queries separadas)
Book.preload(:author)   # 1 query books + 1 query authors

# Eager load (LEFT JOIN)
Book.eager_load(:author)  # 1 query con JOIN

# Referencias (para condiciones en includes)
Book.includes(:author).references(:author).where("authors.name LIKE ?", "%García%")
```

### Pluck y Select Values

```ruby
# Obtener array de valores
Book.pluck(:title)            # ["Rails", "Ruby", ...]
Book.pluck(:id, :title)       # [[1, "Rails"], [2, "Ruby"], ...]

# IDs
Book.ids                      # [1, 2, 3, ...]

# Verificar existencia
Book.exists?(id: 1)           # true/false
Book.where(status: 'draft').exists?

# Cualquiera/Ninguno
Book.any?                     # ¿Hay algún libro?
Book.none?                    # ¿No hay libros?
Book.many?                    # ¿Hay más de uno?
```

## Scopes

Los scopes son consultas reutilizables definidas en el modelo:

```ruby
class Book < ApplicationRecord
  # Scopes simples
  scope :published, -> { where(status: 'published') }
  scope :featured, -> { where(featured: true) }
  scope :recent, -> { order(created_at: :desc) }
  
  # Scope con parámetro
  scope :by_author, ->(author) { where(author: author) }
  scope :published_after, ->(date) { where('published_at > ?', date) }
  
  # Scope con valor por defecto
  scope :status, ->(status = 'published') { where(status: status) }
  
  # Scope que llama a otros scopes
  scope :homepage, -> { published.featured.recent.limit(6) }
  
  # Scope con joins
  scope :by_author_name, ->(name) {
    joins(:author).where("authors.name LIKE ?", "%#{name}%")
  }
  
  # Scope con condicional
  scope :with_pages, ->(min = nil, max = nil) {
    result = all
    result = result.where('pages >= ?', min) if min
    result = result.where('pages <= ?', max) if max
    result
  }
  
  # Scope default
  default_scope { where(deleted_at: nil) }
end
```

**Uso de scopes:**
```ruby
Book.published                    # WHERE status = 'published'
Book.published.featured           # Encadenable
Book.by_author(author)            # Con parámetro
Book.recent.limit(5)              # Combinación
Book.homepage                     # Scope compuesto

# En asociaciones
author.books.published.recent
```

**Scopes vs Métodos de clase:**
```ruby
class Book < ApplicationRecord
  # Scope - siempre retorna Relation
  scope :published, -> { where(status: 'published') }
  
  # Método de clase - puede retornar cualquier cosa
  def self.published
    where(status: 'published')
  end
  
  # Diferencia importante:
  # Si el scope retorna nil, se convierte en all
  scope :featured, -> { nil }  # Retorna Book.all
  
  # El método retorna nil
  def self.featured
    nil
  end
end
```

## Callbacks del Modelo

### Lista de Callbacks

```ruby
class Book < ApplicationRecord
  # ─── CREACIÓN ───
  before_validation :normalize_data
  after_validation :log_errors, if: -> { errors.any? }
  
  before_save :set_defaults
  before_create :generate_slug
  after_create :send_notification
  after_save :update_search_index
  
  around_save :log_changes
  
  # ─── ACTUALIZACIÓN ───
  before_update :track_changes
  after_update :notify_subscribers, if: :saved_change_to_status?
  
  # ─── ELIMINACIÓN ───
  before_destroy :check_can_delete
  after_destroy :cleanup_files
  around_destroy :log_deletion
  
  # ─── COMMITS ───
  after_commit :sync_to_external_service
  after_create_commit :send_welcome_email
  after_update_commit :notify_changes
  after_destroy_commit :remove_from_search
  
  # ─── CONSULTAS ───
  after_find :decrypt_sensitive_data
  after_initialize :set_defaults_on_new
  after_touch :update_parent_timestamp
  
  private
  
  def normalize_data
    self.title = title.strip.titleize if title.present?
    self.isbn = isbn.gsub(/[^0-9]/, '') if isbn.present?
  end
  
  def generate_slug
    self.slug = title.parameterize
  end
  
  def set_defaults_on_new
    self.status ||= 'draft' if new_record?
  end
  
  def check_can_delete
    if orders.any?
      errors.add(:base, "No se puede eliminar un libro con órdenes")
      throw(:abort)  # Detiene la eliminación
    end
  end
end
```

### Orden de Ejecución

```
1. before_validation
2. after_validation
3. before_save
4. before_create / before_update
5. [INSERT/UPDATE en BD]
6. after_create / after_update
7. after_save
8. after_commit / after_rollback
```

### Callbacks Condicionales

```ruby
class Book < ApplicationRecord
  after_save :notify_author, if: :published?
  after_save :log_draft, unless: :published?
  
  after_update :reindex, if: -> { saved_change_to_title? || saved_change_to_description? }
  
  before_destroy :archive_instead, if: :has_orders?
  
  private
  
  def published?
    status == 'published'
  end
  
  def has_orders?
    orders.exists?
  end
end
```

### Detectar Cambios

```ruby
class Book < ApplicationRecord
  before_save :track_status_change
  after_save :notify_on_publish
  
  private
  
  def track_status_change
    if status_changed?
      puts "Status cambiando de #{status_was} a #{status}"
    end
  end
  
  def notify_on_publish
    # Después de guardar, usar saved_change_to_*
    if saved_change_to_status? && status == 'published'
      NotificationMailer.book_published(self).deliver_later
    end
  end
end

# Métodos disponibles para tracking:
# ANTES de guardar:
book.title_changed?      # ¿Cambió?
book.title_was           # Valor anterior
book.title_change        # [valor_anterior, valor_nuevo]
book.changes             # { "title" => ["old", "new"] }

# DESPUÉS de guardar:
book.saved_change_to_title?
book.title_before_last_save
book.saved_change_to_title  # [valor_anterior, valor_nuevo]
book.saved_changes          # { "title" => ["old", "new"] }
```

## Migraciones Avanzadas

### Tipos de Columnas

```ruby
class CreateProducts < ActiveRecord::Migration[8.0]
  def change
    create_table :products do |t|
      # Strings
      t.string :name, limit: 100, null: false
      t.text :description
      
      # Números
      t.integer :quantity, default: 0
      t.bigint :views_count
      t.decimal :price, precision: 10, scale: 2
      t.float :rating
      
      # Booleanos
      t.boolean :active, default: true, null: false
      
      # Fechas
      t.date :release_date
      t.time :available_from
      t.datetime :last_sold_at
      t.timestamp :processed_at
      
      # JSON (PostgreSQL)
      t.json :metadata
      t.jsonb :settings  # Más eficiente para consultas
      
      # Arrays (PostgreSQL)
      t.string :tags, array: true, default: []
      
      # Especiales
      t.binary :file_data
      t.uuid :external_id
      t.inet :ip_address        # PostgreSQL
      t.cidr :network           # PostgreSQL
      t.macaddr :mac            # PostgreSQL
      t.daterange :available    # PostgreSQL
      
      # Referencias
      t.references :category, foreign_key: true
      t.belongs_to :user, foreign_key: true  # Alias
      
      t.timestamps
    end
    
    # Índices
    add_index :products, :name
    add_index :products, :external_id, unique: true
    add_index :products, [:category_id, :name]
    add_index :products, :tags, using: :gin  # Para arrays
  end
end
```

### Modificar Tablas Existentes

```ruby
class AddFieldsToBooks < ActiveRecord::Migration[8.0]
  def change
    # Añadir columna
    add_column :books, :subtitle, :string
    add_column :books, :edition, :integer, default: 1
    
    # Añadir índice
    add_index :books, :isbn, unique: true
    
    # Añadir referencia
    add_reference :books, :publisher, foreign_key: true
    
    # Renombrar columna
    rename_column :books, :author_name, :legacy_author
    
    # Cambiar tipo (reversible solo en algunos casos)
    change_column :books, :pages, :bigint
    
    # Cambiar default
    change_column_default :books, :status, from: nil, to: 'draft'
    
    # Hacer nullable/not null
    change_column_null :books, :title, false  # NOT NULL
    change_column_null :books, :subtitle, true  # NULLABLE
    
    # Eliminar columna
    remove_column :books, :legacy_author, :string
    
    # Eliminar índice
    remove_index :books, :isbn
  end
end
```

### Migraciones de Datos

```ruby
class PopulateBookSlugs < ActiveRecord::Migration[8.0]
  def up
    Book.find_each do |book|
      book.update_column(:slug, book.title.parameterize)
    end
  end
  
  def down
    Book.update_all(slug: nil)
  end
end

# Para grandes volúmenes, usa batches:
class BackfillUserNames < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!  # Necesario para cambios en batches
  
  def up
    User.in_batches(of: 1000) do |batch|
      batch.update_all("display_name = CONCAT(first_name, ' ', last_name)")
    end
  end
end
```

### Comandos de Migración

```bash
# Crear migración
rails generate migration AddSubtitleToBooks subtitle:string

# Ejecutar migraciones pendientes
rails db:migrate

# Rollback última migración
rails db:rollback

# Rollback N migraciones
rails db:rollback STEP=3

# Ejecutar migración específica
rails db:migrate:up VERSION=20240119123456

# Rehacer última migración
rails db:migrate:redo

# Ver estado de migraciones
rails db:migrate:status

# Reiniciar BD (¡DESTRUYE DATOS!)
rails db:reset       # drop + create + migrate + seed
rails db:setup       # create + migrate + seed (si no existe)
```

## Helpers de Vista

### Crear Helpers

```ruby
# app/helpers/books_helper.rb
module BooksHelper
  def book_status_badge(book)
    classes = case book.status
              when 'published' then 'bg-green-100 text-green-800'
              when 'draft' then 'bg-yellow-100 text-yellow-800'
              else 'bg-gray-100 text-gray-800'
              end
    
    content_tag(:span, book.status.humanize, class: "px-2 py-1 rounded-full text-sm #{classes}")
  end
  
  def book_cover(book, size: :medium)
    sizes = { small: 100, medium: 200, large: 400 }
    width = sizes[size]
    
    if book.cover.attached?
      image_tag book.cover.variant(resize_to_limit: [width, width * 1.5]),
                class: "rounded shadow"
    else
      content_tag(:div, class: "bg-gray-200 rounded flex items-center justify-center",
                  style: "width: #{width}px; height: #{width * 1.5}px") do
        content_tag(:span, book.title.first(2).upcase, class: "text-2xl text-gray-400")
      end
    end
  end
  
  def reading_time(book)
    return nil unless book.pages
    
    minutes = (book.pages * 2.5).round  # ~2.5 min por página
    hours = minutes / 60
    remaining_minutes = minutes % 60
    
    if hours > 0
      "#{hours}h #{remaining_minutes}min de lectura"
    else
      "#{minutes} min de lectura"
    end
  end
end
```

**Uso en vistas:**
```erb
<%= book_status_badge(@book) %>
<%= book_cover(@book, size: :large) %>
<p><%= reading_time(@book) %></p>
```

### Helpers Globales

```ruby
# app/helpers/application_helper.rb
module ApplicationHelper
  def page_title(title = nil)
    base = "Mi Biblioteca"
    title.present? ? "#{title} | #{base}" : base
  end
  
  def flash_class(type)
    {
      notice: "bg-green-100 border-green-500 text-green-700",
      alert: "bg-red-100 border-red-500 text-red-700",
      warning: "bg-yellow-100 border-yellow-500 text-yellow-700"
    }[type.to_sym] || "bg-blue-100 border-blue-500 text-blue-700"
  end
  
  def active_link_class(path)
    current_page?(path) ? "text-blue-600 font-bold" : "text-gray-600"
  end
  
  def format_date(date, format = :long)
    return nil unless date
    
    case format
    when :short then date.strftime("%d/%m/%y")
    when :long then date.strftime("%d de %B de %Y")
    when :relative then time_ago_in_words(date) + " ago"
    else date.to_s
    end
  end
  
  def truncate_html(html, length: 100)
    strip_tags(html).truncate(length)
  end
end
```

## Service Objects

Los servicios encapsulan lógica de negocio compleja:

```ruby
# app/services/book_publication_service.rb
class BookPublicationService
  def initialize(book, user)
    @book = book
    @user = user
  end
  
  def call
    return failure("Solo el autor puede publicar") unless can_publish?
    return failure("El libro necesita revisión") unless reviewed?
    
    ActiveRecord::Base.transaction do
      @book.update!(status: 'published', published_at: Time.current)
      create_publication_event
      notify_subscribers
      update_search_index
    end
    
    success
  rescue ActiveRecord::RecordInvalid => e
    failure(e.message)
  end
  
  private
  
  def can_publish?
    @book.user == @user || @user.admin?
  end
  
  def reviewed?
    @book.reviews.approved.exists?
  end
  
  def create_publication_event
    Event.create!(
      eventable: @book,
      user: @user,
      action: 'published'
    )
  end
  
  def notify_subscribers
    @book.author.subscribers.find_each do |subscriber|
      NotificationMailer.new_book(subscriber, @book).deliver_later
    end
  end
  
  def update_search_index
    SearchIndexJob.perform_later(@book)
  end
  
  def success
    OpenStruct.new(success?: true, book: @book)
  end
  
  def failure(message)
    OpenStruct.new(success?: false, error: message)
  end
end

# Uso en controlador:
class BooksController < ApplicationController
  def publish
    result = BookPublicationService.new(@book, current_user).call
    
    if result.success?
      redirect_to @book, notice: 'Libro publicado!'
    else
      redirect_to @book, alert: result.error
    end
  end
end
```

### Service con Clase Base

```ruby
# app/services/application_service.rb
class ApplicationService
  def self.call(...)
    new(...).call
  end
end

# app/services/order_creation_service.rb
class OrderCreationService < ApplicationService
  def initialize(user:, items:, coupon: nil)
    @user = user
    @items = items
    @coupon = coupon
  end
  
  def call
    # ... lógica
  end
end

# Uso más limpio:
result = OrderCreationService.call(user: current_user, items: cart_items)
```

## Jobs en Background

### Crear un Job

```ruby
# app/jobs/send_welcome_email_job.rb
class SendWelcomeEmailJob < ApplicationJob
  queue_as :default
  
  retry_on Net::SMTPError, wait: 5.minutes, attempts: 3
  discard_on ActiveRecord::RecordNotFound
  
  def perform(user_id)
    user = User.find(user_id)
    UserMailer.welcome(user).deliver_now
  end
end

# Uso:
SendWelcomeEmailJob.perform_later(user.id)

# Con delay:
SendWelcomeEmailJob.set(wait: 1.hour).perform_later(user.id)

# En cola específica:
SendWelcomeEmailJob.set(queue: :mailers).perform_later(user.id)
```

### Job más Complejo

```ruby
class GenerateReportJob < ApplicationJob
  queue_as :reports
  
  def perform(report_id)
    report = Report.find(report_id)
    report.update!(status: 'processing')
    
    data = collect_data(report)
    file = generate_pdf(data)
    
    report.file.attach(io: file, filename: "report_#{report.id}.pdf")
    report.update!(status: 'completed', completed_at: Time.current)
    
    ReportMailer.completed(report).deliver_later
  rescue StandardError => e
    report.update!(status: 'failed', error_message: e.message)
    raise  # Re-raise para que el job se reintente
  end
  
  private
  
  def collect_data(report)
    # ...
  end
  
  def generate_pdf(data)
    # ...
  end
end
```

## Internacionalización (I18n)

### Configuración

```ruby
# config/application.rb
config.i18n.default_locale = :es
config.i18n.available_locales = [:es, :en]
config.i18n.fallbacks = true
```

### Archivos de Traducción

```yaml
# config/locales/es.yml
es:
  hello: "Hola"
  
  activerecord:
    models:
      book:
        one: "Libro"
        other: "Libros"
      author:
        one: "Autor"
        other: "Autores"
    attributes:
      book:
        title: "Título"
        pages: "Páginas"
        published_at: "Fecha de publicación"
  
  books:
    index:
      title: "Todos los libros"
      empty: "No hay libros disponibles"
    show:
      reading_time: "%{time} de lectura"
    create:
      success: "Libro creado exitosamente"
      error: "Error al crear el libro"
  
  helpers:
    submit:
      book:
        create: "Crear libro"
        update: "Actualizar libro"
```

### Uso de Traducciones

```ruby
# En vistas:
<%= t('books.index.title') %>
<%= t('.title') %>  # Shorthand: books/index.title

# Con interpolación:
<%= t('books.show.reading_time', time: '2 horas') %>

# Pluralización:
<%= t('activerecord.models.book', count: @books.count) %>

# En modelos:
Book.model_name.human              # "Libro"
Book.human_attribute_name(:title)  # "Título"

# En controladores:
flash[:notice] = t('books.create.success')
```

### Cambiar Idioma Dinámicamente

```ruby
class ApplicationController < ActionController::Base
  around_action :switch_locale
  
  private
  
  def switch_locale(&action)
    locale = params[:locale] || session[:locale] || I18n.default_locale
    I18n.with_locale(locale, &action)
  end
end
```

## Seguridad en Rails

### Protecciones Automáticas

```ruby
# CSRF Protection (activado por defecto)
class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception
end

# En formularios, Rails añade automáticamente:
<%= form_with model: @book do |f| %>
  <%= hidden_field_tag :authenticity_token, form_authenticity_token %>
  ...
<% end %>
```

### SQL Injection Prevention

```ruby
# MAL - Vulnerable
Book.where("title = '#{params[:title]}'")

# BIEN - Seguro
Book.where(title: params[:title])
Book.where("title = ?", params[:title])
Book.where("title = :title", title: params[:title])
```

### XSS Prevention

```erb
<!-- Rails escapa HTML por defecto -->
<%= @book.description %>  <!-- Seguro -->

<!-- Si necesitas HTML sin escapar: -->
<%= raw @book.html_content %>  <!-- ¡PELIGROSO! -->
<%= @book.html_content.html_safe %>  <!-- ¡PELIGROSO! -->

<!-- Usar sanitize para contenido de usuario -->
<%= sanitize @book.html_content, tags: %w[p br strong em] %>
```

### Strong Parameters

```ruby
# Siempre definir parámetros permitidos
def book_params
  params.require(:book).permit(:title, :author_id, :description)
end
```

### Autenticación y Autorización

```ruby
# Autenticación con Devise
before_action :authenticate_user!

# Autorización manual
before_action :authorize_admin!, only: [:destroy]

def authorize_admin!
  redirect_to root_path, alert: 'Acceso denegado' unless current_user.admin?
end

# O usar gema como Pundit
class BookPolicy < ApplicationPolicy
  def update?
    record.user == user || user.admin?
  end
end
```

## Testing Básico

### Test de Modelo

```ruby
# test/models/book_test.rb
require 'test_helper'

class BookTest < ActiveSupport::TestCase
  test "debe tener título" do
    book = Book.new(author: authors(:one))
    assert_not book.valid?
    assert_includes book.errors[:title], "can't be blank"
  end
  
  test "ISBN debe ser único" do
    existing = books(:rails_book)
    book = Book.new(title: "Otro", isbn: existing.isbn)
    assert_not book.valid?
  end
  
  test "scope published retorna solo publicados" do
    assert_equal 3, Book.published.count
    assert Book.published.all? { |b| b.status == 'published' }
  end
end
```

### Test de Controlador

```ruby
# test/controllers/books_controller_test.rb
require 'test_helper'

class BooksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @book = books(:rails_book)
    @user = users(:john)
  end
  
  test "index muestra todos los libros" do
    get books_url
    assert_response :success
    assert_select 'h1', 'Libros'
  end
  
  test "crear libro requiere autenticación" do
    assert_no_difference('Book.count') do
      post books_url, params: { book: { title: 'Nuevo' } }
    end
    assert_redirected_to new_user_session_path
  end
  
  test "crear libro autenticado" do
    sign_in @user
    
    assert_difference('Book.count', 1) do
      post books_url, params: { book: { title: 'Nuevo', author_id: authors(:one).id } }
    end
    assert_redirected_to book_path(Book.last)
  end
end
```

## Tips de Debugging

### Consola de Rails

```bash
rails console
rails c  # shorthand

# En producción (read-only por defecto)
rails console --sandbox
```

### Debugger

```ruby
# En cualquier parte del código:
debugger  # Pausa la ejecución

# O con byebug:
byebug

# Comandos en debugger:
# next - siguiente línea
# step - entrar en método
# continue - continuar ejecución
# p variable - imprimir variable
# where - ver stack trace
```

### Logging

```ruby
# En controladores/modelos:
Rails.logger.debug "Variables: #{@book.inspect}"
Rails.logger.info "Usuario #{current_user.id} creó libro"
Rails.logger.warn "Stock bajo para #{@book.title}"
Rails.logger.error "Error al procesar: #{e.message}"

# Ver SQL queries:
ActiveRecord::Base.logger = Logger.new(STDOUT)
```

### Ver Consultas SQL

```ruby
# En consola:
Book.where(status: 'published').to_sql
# => "SELECT * FROM books WHERE status = 'published'"

# Explain query:
Book.where(status: 'published').explain
```

## Checklist de Buenas Prácticas

- [ ] Usa scopes para consultas reutilizables
- [ ] Implementa callbacks solo cuando sea necesario
- [ ] Mantén las migraciones reversibles
- [ ] Crea helpers para lógica de vista
- [ ] Usa servicios para lógica de negocio compleja
- [ ] Implementa jobs para tareas pesadas
- [ ] Traduce todos los textos al usuario
- [ ] Nunca confíes en input del usuario
- [ ] Escribe tests para funcionalidad crítica
- [ ] Usa logging apropiado

---

¡Con esto completas los fundamentos de Rails! Ahora tienes las herramientas para construir aplicaciones robustas y mantenibles.

**Recursos adicionales:**
- [Rails Guides](https://guides.rubyonrails.org/)
- [Rails API](https://api.rubyonrails.org/)
- [RailsCasts](http://railscasts.com/) (archivo)
- [GoRails](https://gorails.com/)
