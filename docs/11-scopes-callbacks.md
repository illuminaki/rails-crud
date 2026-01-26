# Scopes y Callbacks en Rails - Guia Teorica Completa

Este documento explica en detalle dos conceptos fundamentales de Active Record en Rails: **Scopes** y **Callbacks**. Entender estos conceptos te permitira escribir codigo mas limpio, reutilizable y mantenible.

---

## Tabla de Contenidos

1. [Scopes - Introduccion](#scopes---introduccion)
2. [Por que usar Scopes en lugar de SQL directo](#por-que-usar-scopes-en-lugar-de-sql-directo)
3. [Tipos de Scopes](#tipos-de-scopes)
4. [Encadenamiento de Scopes](#encadenamiento-de-scopes)
5. [Scopes vs Metodos de Clase](#scopes-vs-metodos-de-clase)
6. [Callbacks - Introduccion](#callbacks---introduccion)
7. [Ciclo de Vida de un Modelo](#ciclo-de-vida-de-un-modelo)
8. [Tipos de Callbacks](#tipos-de-callbacks)
9. [Callbacks Condicionales](#callbacks-condicionales)
10. [Buenas Practicas](#buenas-practicas)
11. [Ejemplos Practicos](#ejemplos-practicos)

---

## Scopes - Introduccion

Los **Scopes** son consultas predefinidas y reutilizables que se definen en los modelos de Active Record. Permiten encapsular logica de consultas SQL complejas en metodos simples y expresivos.

### Sintaxis Basica

```ruby
class Book < ApplicationRecord
  # Scope simple sin parametros
  scope :recent, -> { order(created_at: :desc) }
  
  # Scope con parametros
  scope :published_in, ->(year) { where(published_year: year) }
end
```

### Como se Usan

```ruby
# Usar el scope
Book.recent
# SQL: SELECT * FROM books ORDER BY created_at DESC

Book.published_in(2024)
# SQL: SELECT * FROM books WHERE published_year = 2024
```

---

## Por que usar Scopes en lugar de SQL directo

### El Problema con SQL Directo

Imagina que necesitas obtener libros recientes en varios lugares de tu aplicacion:

```ruby
# En el controlador de libros
books = Book.where("created_at >= ?", 7.days.ago).order(created_at: :desc)

# En otro controlador
latest_books = Book.where("created_at >= ?", 7.days.ago).order(created_at: :desc)

# En una vista o helper
@books = Book.where("created_at >= ?", 7.days.ago).order(created_at: :desc)
```

**Problemas:**

1. **Duplicacion de codigo**: La misma consulta se repite en multiples lugares
2. **Dificil de mantener**: Si necesitas cambiar la logica, debes buscar y modificar cada instancia
3. **Propenso a errores**: Es facil cometer errores de sintaxis SQL
4. **Menos legible**: El codigo es mas dificil de entender rapidamente

### La Solucion con Scopes

```ruby
# Definido UNA sola vez en el modelo
class Book < ApplicationRecord
  scope :recent, -> { where("created_at >= ?", 7.days.ago).order(created_at: :desc) }
end

# Usado en cualquier parte de la aplicacion
books = Book.recent
latest_books = Book.recent
@books = Book.recent
```

### Ventajas de los Scopes

| Aspecto | SQL Directo | Scopes |
|---------|-------------|--------|
| **Reutilizacion** | Hay que copiar/pegar la consulta | Definido una vez, usado en todas partes |
| **Mantenibilidad** | Cambios en multiples archivos | Cambio en un solo lugar |
| **Legibilidad** | `where("title ILIKE ?", "%#{q}%")` | `Book.title_contains("Rails")` |
| **Testabilidad** | Dificil de testear aisladamente | Facil de testear unitariamente |
| **Encadenamiento** | Consultas complejas y verbosas | `Book.recent.published_in(2024)` |
| **Seguridad** | Mayor riesgo de SQL injection | Rails sanitiza automaticamente |

### Ejemplo Comparativo Detallado

#### Sin Scopes (SQL Directo)

```ruby
# controlador/books_controller.rb
def index
  @books = Book.where("published_year >= ?", 2020)
               .where("title ILIKE ?", "%ruby%")
               .order(created_at: :desc)
               .limit(10)
end

# controlador/home_controller.rb
def dashboard
  @recent_books = Book.where("published_year >= ?", 2020)
                      .where("title ILIKE ?", "%ruby%")
                      .order(created_at: :desc)
                      .limit(5)
end

# mailer/book_mailer.rb
def weekly_digest
  @books = Book.where("published_year >= ?", 2020)
               .where("title ILIKE ?", "%ruby%")
               .order(created_at: :desc)
               .limit(10)
end
```

#### Con Scopes

```ruby
# modelo/book.rb
class Book < ApplicationRecord
  scope :modern, -> { where("published_year >= ?", 2020) }
  scope :title_contains, ->(text) { where("title ILIKE ?", "%#{text}%") }
  scope :recent, -> { order(created_at: :desc) }
  scope :limited, ->(count) { limit(count) }
end

# controlador/books_controller.rb
def index
  @books = Book.modern.title_contains("ruby").recent.limited(10)
end

# controlador/home_controller.rb
def dashboard
  @recent_books = Book.modern.title_contains("ruby").recent.limited(5)
end

# mailer/book_mailer.rb
def weekly_digest
  @books = Book.modern.title_contains("ruby").recent.limited(10)
end
```

---

## Tipos de Scopes

### 1. Scopes Simples (Sin Parametros)

```ruby
class Book < ApplicationRecord
  # Ordenamiento
  scope :recent, -> { order(created_at: :desc) }
  scope :oldest, -> { order(created_at: :asc) }
  scope :alphabetical, -> { order(title: :asc) }
  
  # Filtros de estado
  scope :published, -> { where(status: 'published') }
  scope :draft, -> { where(status: 'draft') }
  
  # Filtros de tiempo
  scope :created_today, -> { where(created_at: Date.current.all_day) }
  scope :created_this_week, -> { where(created_at: Date.current.all_week) }
  scope :created_this_month, -> { where(created_at: Date.current.all_month) }
end
```

**SQL Generado:**

```sql
-- Book.recent
SELECT * FROM books ORDER BY created_at DESC;

-- Book.created_today
SELECT * FROM books 
WHERE created_at >= '2024-01-21 00:00:00' 
AND created_at < '2024-01-22 00:00:00';
```

### 2. Scopes con Parametros

```ruby
class Book < ApplicationRecord
  # Un parametro
  scope :published_in, ->(year) { where(published_year: year) }
  scope :by_author, ->(name) { where("author ILIKE ?", "%#{name}%") }
  scope :limited, ->(count) { limit(count) }
  
  # Multiples parametros
  scope :published_between, ->(start_year, end_year) { 
    where(published_year: start_year..end_year) 
  }
  
  # Parametros opcionales con valor por defecto
  scope :created_last_days, ->(days = 7) { 
    where("created_at >= ?", days.days.ago) 
  }
end
```

**SQL Generado:**

```sql
-- Book.published_in(2024)
SELECT * FROM books WHERE published_year = 2024;

-- Book.published_between(2020, 2024)
SELECT * FROM books WHERE published_year BETWEEN 2020 AND 2024;

-- Book.by_author("King")
SELECT * FROM books WHERE author ILIKE '%King%';
```

### 3. Scopes con Joins

```ruby
class Book < ApplicationRecord
  has_many :books_categories
  has_many :categories, through: :books_categories
  
  # INNER JOIN: Solo libros que tienen categorias
  scope :with_categories, -> { joins(:books_categories).distinct }
  
  # LEFT OUTER JOIN: Todos los libros, con o sin categorias
  scope :without_categories, -> { 
    left_outer_joins(:books_categories).where(books_categories: { id: nil }) 
  }
  
  # Join con condicion
  scope :in_category, ->(category_name) {
    joins(:categories).where(categories: { name: category_name })
  }
end
```

**SQL Generado:**

```sql
-- Book.with_categories
SELECT DISTINCT books.* 
FROM books 
INNER JOIN books_categories ON books_categories.book_id = books.id;

-- Book.without_categories
SELECT books.* 
FROM books 
LEFT OUTER JOIN books_categories ON books_categories.book_id = books.id
WHERE books_categories.id IS NULL;

-- Book.in_category("Fiction")
SELECT books.* 
FROM books 
INNER JOIN books_categories ON books_categories.book_id = books.id
INNER JOIN categories ON categories.id = books_categories.category_id
WHERE categories.name = 'Fiction';
```

### 4. Scopes con Agrupamiento

```ruby
class Category < ApplicationRecord
  has_many :books_categories
  has_many :books, through: :books_categories
  
  # Categorias con al menos N libros
  scope :with_at_least_books, ->(count) {
    left_joins(:books_categories)
      .group(:id)
      .having("COUNT(books_categories.id) >= ?", count)
  }
  
  # Ordenadas por cantidad de libros (populares primero)
  scope :popular, -> {
    left_joins(:books_categories)
      .group(:id)
      .order("COUNT(books_categories.id) DESC")
  }
end
```

**SQL Generado:**

```sql
-- Category.with_at_least_books(5)
SELECT categories.* 
FROM categories 
LEFT JOIN books_categories ON books_categories.category_id = categories.id
GROUP BY categories.id 
HAVING COUNT(books_categories.id) >= 5;

-- Category.popular
SELECT categories.* 
FROM categories 
LEFT JOIN books_categories ON books_categories.category_id = categories.id
GROUP BY categories.id 
ORDER BY COUNT(books_categories.id) DESC;
```

### 5. Scopes con Subconsultas

```ruby
class Book < ApplicationRecord
  # Libros de los usuarios mas activos
  scope :by_active_users, -> {
    where(user_id: User.select(:id).with_at_least_books(5))
  }
  
  # Libros en las categorias mas populares
  scope :in_popular_categories, -> {
    where(id: BooksCategory.select(:book_id)
      .where(category_id: Category.popular.limit(3)))
  }
end
```

---

## Encadenamiento de Scopes

Una de las caracteristicas mas poderosas de los scopes es la capacidad de encadenarlos:

```ruby
class Book < ApplicationRecord
  scope :recent, -> { order(created_at: :desc) }
  scope :published_in, ->(year) { where(published_year: year) }
  scope :by_author, ->(name) { where("author ILIKE ?", "%#{name}%") }
  scope :with_description, -> { where.not(description: [nil, ""]) }
  scope :limited, ->(count) { limit(count) }
end

# Encadenamiento
Book.recent.published_in(2024).by_author("King").with_description.limited(5)
```

**SQL Generado:**

```sql
SELECT * FROM books 
WHERE published_year = 2024 
AND author ILIKE '%King%' 
AND (description IS NOT NULL AND description != '')
ORDER BY created_at DESC 
LIMIT 5;
```

### Scopes Compuestos

Puedes crear scopes que combinen otros scopes:

```ruby
class Book < ApplicationRecord
  scope :recent, -> { order(created_at: :desc) }
  scope :published, -> { where(status: 'published') }
  scope :with_description, -> { where.not(description: [nil, ""]) }
  
  # Scope compuesto que usa otros scopes
  scope :featured, -> { published.with_description.recent.limit(5) }
end

# Uso
Book.featured
```

---

## Scopes vs Metodos de Clase

Puedes lograr el mismo resultado con metodos de clase:

```ruby
class Book < ApplicationRecord
  # Usando scope
  scope :published_in, ->(year) { where(published_year: year) }
  
  # Usando metodo de clase (equivalente)
  def self.published_after(year)
    where("published_year > ?", year)
  end
end

# Ambos se usan igual
Book.published_in(2024)
Book.published_after(2020)
```

### Diferencia Clave

La diferencia principal esta en como manejan `nil`:

```ruby
class Book < ApplicationRecord
  scope :status, ->(status) { where(status: status) }
  
  def self.status_method(status)
    where(status: status)
  end
end

# Con scope: si el parametro es nil, retorna TODOS los registros
Book.status(nil)  # Returns: SELECT * FROM books

# Con metodo: retorna registros donde status IS NULL
Book.status_method(nil)  # Returns: SELECT * FROM books WHERE status IS NULL
```

### Cuando Usar Cada Uno

| Usar Scope | Usar Metodo de Clase |
|------------|---------------------|
| Consultas simples y directas | Logica condicional compleja |
| Encadenamiento frecuente | Cuando necesitas manejar `nil` explicitamente |
| Codigo predecible | Cuando necesitas early returns |

```ruby
class Book < ApplicationRecord
  # Mejor como scope
  scope :recent, -> { order(created_at: :desc) }
  
  # Mejor como metodo (logica compleja)
  def self.search(query)
    return all if query.blank?
    
    query = query.strip.downcase
    where("title ILIKE :q OR author ILIKE :q OR description ILIKE :q", q: "%#{query}%")
  end
end
```

---

## Callbacks - Introduccion

Los **Callbacks** son metodos que se ejecutan automaticamente en ciertos puntos del ciclo de vida de un objeto Active Record. Permiten ejecutar logica antes o despues de eventos como crear, actualizar, eliminar o validar registros.

### Sintaxis Basica

```ruby
class Book < ApplicationRecord
  # Sintaxis con simbolo (mas comun)
  before_save :normalize_title
  
  # Sintaxis con bloque
  before_save { self.title = title.strip }
  
  # Sintaxis con lambda
  before_save -> { self.title = title.strip }
  
  private
  
  def normalize_title
    self.title = title.strip.titleize if title.present?
  end
end
```

---

## Ciclo de Vida de un Modelo

Cuando creas, actualizas o eliminas un registro, Rails ejecuta una serie de callbacks en un orden especifico:

### Al Crear (CREATE)

```
before_validation
after_validation
before_save
around_save
before_create
around_create
  [INSERT en la base de datos]
after_create
after_save
after_commit / after_rollback
```

### Al Actualizar (UPDATE)

```
before_validation
after_validation
before_save
around_save
before_update
around_update
  [UPDATE en la base de datos]
after_update
after_save
after_commit / after_rollback
```

### Al Eliminar (DELETE)

```
before_destroy
around_destroy
  [DELETE en la base de datos]
after_destroy
after_commit / after_rollback
```

---

## Tipos de Callbacks

### 1. Callbacks de Validacion

```ruby
class User < ApplicationRecord
  before_validation :normalize_email
  after_validation :log_errors
  
  private
  
  def normalize_email
    self.email = email.downcase.strip if email.present?
  end
  
  def log_errors
    Rails.logger.warn("Validation errors: #{errors.full_messages}") if errors.any?
  end
end
```

### 2. Callbacks de Guardado (Create/Update)

```ruby
class Book < ApplicationRecord
  before_save :set_slug
  after_save :notify_admin
  
  # Solo al crear
  before_create :set_defaults
  after_create :send_welcome_email
  
  # Solo al actualizar
  before_update :track_changes
  after_update :clear_cache
  
  private
  
  def set_slug
    self.slug = title.parameterize if title_changed?
  end
  
  def set_defaults
    self.status ||= 'draft'
    self.views_count ||= 0
  end
  
  def track_changes
    if title_changed?
      Rails.logger.info "Title changing from '#{title_was}' to '#{title}'"
    end
  end
end
```

### 3. Callbacks de Eliminacion

```ruby
class Book < ApplicationRecord
  before_destroy :check_if_deletable
  after_destroy :cleanup_files
  
  private
  
  def check_if_deletable
    if featured?
      errors.add(:base, "No se puede eliminar un libro destacado")
      throw(:abort)  # Cancela la eliminacion
    end
  end
  
  def cleanup_files
    # Eliminar archivos asociados
    cover_image.purge if cover_image.attached?
  end
end
```

### 4. Callbacks de Transaccion

```ruby
class Order < ApplicationRecord
  after_commit :send_confirmation_email, on: :create
  after_commit :notify_update, on: :update
  after_rollback :log_failure
  
  private
  
  def send_confirmation_email
    # Se ejecuta SOLO si la transaccion se completo exitosamente
    OrderMailer.confirmation(self).deliver_later
  end
  
  def notify_update
    # Notificar cambios despues de commit
    NotificationService.order_updated(self)
  end
  
  def log_failure
    Rails.logger.error "Transaction failed for order #{id}"
  end
end
```

### 5. Around Callbacks

Los around callbacks envuelven la accion y permiten ejecutar codigo antes y despues:

```ruby
class Book < ApplicationRecord
  around_save :log_save_duration
  
  private
  
  def log_save_duration
    start_time = Time.current
    Rails.logger.info "Starting save for book #{title}..."
    
    yield  # Ejecuta la accion (save)
    
    duration = Time.current - start_time
    Rails.logger.info "Save completed in #{duration.round(2)} seconds"
  end
end
```

---

## Callbacks Condicionales

### Usando :if y :unless

```ruby
class Book < ApplicationRecord
  # Con simbolo (llama a un metodo)
  before_save :notify_admin, if: :title_changed?
  after_create :send_notification, unless: :draft?
  
  # Con Proc/Lambda
  before_save :set_published_at, if: -> { status_changed? && status == 'published' }
  after_update :clear_cache, if: Proc.new { |book| book.saved_change_to_title? }
  
  # Multiples condiciones
  after_save :complex_action, if: :published?, unless: :archived?
  
  private
  
  def draft?
    status == 'draft'
  end
  
  def published?
    status == 'published'
  end
end
```

### Especificando Contexto (on:)

```ruby
class Book < ApplicationRecord
  # Solo al crear
  before_validation :set_defaults, on: :create
  
  # Solo al actualizar
  after_save :notify_changes, on: :update
  
  # En multiples contextos
  before_validation :normalize_data, on: [:create, :update]
end
```

---

## Buenas Practicas

### Para Scopes

**SI hacer:**

```ruby
class Book < ApplicationRecord
  # Scopes pequenos y enfocados
  scope :published, -> { where(status: 'published') }
  scope :recent, -> { order(created_at: :desc) }
  
  # Nombres descriptivos
  scope :created_this_week, -> { where(created_at: Date.current.all_week) }
  
  # Documentar SQL complejo
  # SQL: SELECT DISTINCT books.* FROM books INNER JOIN...
  scope :with_categories, -> { joins(:books_categories).distinct }
end
```

**NO hacer:**

```ruby
class Book < ApplicationRecord
  # EVITAR: Scopes con efectos secundarios
  scope :published, -> { 
    where(status: 'published')
    NotificationService.track_access  # MAL!
  }
  
  # EVITAR: Scopes demasiado especificos
  scope :published_in_2024_by_stephen_king_with_horror_category, -> { ... }
  
  # EVITAR: Nombres confusos
  scope :get_books, -> { all }  # Redundante
end
```

### Para Callbacks

**SI hacer:**

```ruby
class Book < ApplicationRecord
  # Callbacks pequenos y enfocados
  before_save :normalize_title
  after_create :log_creation
  
  # Usar condicionales apropiadamente
  after_update :notify_changes, if: :saved_change_to_status?
  
  # Metodos privados claramente nombrados
  private
  
  def normalize_title
    self.title = title.strip.titleize if title.present?
  end
end
```

**NO hacer:**

```ruby
class Book < ApplicationRecord
  # EVITAR: Callbacks con demasiada logica
  before_save :do_everything
  
  # EVITAR: Callbacks que hacen llamadas externas sin control
  after_create :call_external_api  # Puede fallar y romper el save
  
  # EVITAR: Modificar otros modelos sin cuidado
  after_save :update_all_related_records  # Puede causar problemas de rendimiento
  
  private
  
  def do_everything
    normalize_title
    set_slug
    calculate_price
    send_notification
    update_cache
    sync_with_external_service
    # Esto es demasiado!
  end
end
```

### Patron Recomendado para Operaciones Externas

```ruby
class Book < ApplicationRecord
  # Para operaciones que pueden fallar (APIs, emails)
  # Usar after_commit para asegurar que la transaccion se completo
  after_commit :send_notification, on: :create
  
  # Mejor aun: usar jobs en segundo plano
  after_commit :schedule_notification, on: :create
  
  private
  
  def schedule_notification
    BookNotificationJob.perform_later(id)
  end
end
```

---

## Ejemplos Practicos

### Ejemplo 1: Sistema de Busqueda con Scopes

```ruby
class Book < ApplicationRecord
  scope :search, ->(query) {
    return all if query.blank?
    where("title ILIKE :q OR author ILIKE :q OR description ILIKE :q", q: "%#{query}%")
  }
  
  scope :filter_by_year, ->(year) {
    return all if year.blank?
    where(published_year: year)
  }
  
  scope :filter_by_category, ->(category_id) {
    return all if category_id.blank?
    joins(:categories).where(categories: { id: category_id })
  }
  
  scope :sort_by, ->(field, direction = :asc) {
    valid_fields = %w[title author published_year created_at]
    valid_directions = %w[asc desc]
    
    field = 'created_at' unless valid_fields.include?(field.to_s)
    direction = 'desc' unless valid_directions.include?(direction.to_s)
    
    order("#{field} #{direction}")
  }
end

# En el controlador
class BooksController < ApplicationController
  def index
    @books = Book.search(params[:q])
                 .filter_by_year(params[:year])
                 .filter_by_category(params[:category_id])
                 .sort_by(params[:sort], params[:direction])
                 .page(params[:page])
  end
end
```

### Ejemplo 2: Normalizacion con Callbacks

```ruby
class User < ApplicationRecord
  before_validation :normalize_phone
  before_validation :normalize_name
  before_save :normalize_email
  after_create :send_welcome_email
  after_update :notify_profile_changes, if: :saved_changes?
  
  private
  
  def normalize_phone
    return if phone.blank?
    # Eliminar todo excepto numeros
    self.phone = phone.gsub(/\D/, '')
  end
  
  def normalize_name
    self.first_name = first_name.strip.titleize if first_name.present?
    self.last_name = last_name.strip.titleize if last_name.present?
  end
  
  def normalize_email
    self.email = email.downcase.strip if email.present?
  end
  
  def send_welcome_email
    UserMailer.welcome(self).deliver_later
  end
  
  def notify_profile_changes
    NotificationService.profile_updated(self)
  end
end
```

### Ejemplo 3: Auditoria con Callbacks

```ruby
class Book < ApplicationRecord
  after_create :log_creation
  after_update :log_changes
  after_destroy :log_destruction
  
  private
  
  def log_creation
    AuditLog.create!(
      auditable: self,
      action: 'create',
      user: Current.user,
      changes: attributes.except('id', 'created_at', 'updated_at')
    )
  end
  
  def log_changes
    return unless saved_changes.any?
    
    AuditLog.create!(
      auditable: self,
      action: 'update',
      user: Current.user,
      changes: saved_changes.except('updated_at')
    )
  end
  
  def log_destruction
    AuditLog.create!(
      auditable_type: self.class.name,
      auditable_id: id,
      action: 'destroy',
      user: Current.user,
      changes: { 'deleted_record' => attributes }
    )
  end
end
```

### Ejemplo 4: Scope Default

```ruby
class Book < ApplicationRecord
  # CUIDADO: default_scope aplica a TODAS las consultas
  default_scope { where(deleted_at: nil) }
  
  # Para obtener registros eliminados
  scope :deleted, -> { unscoped.where.not(deleted_at: nil) }
  scope :with_deleted, -> { unscoped }
  
  # Soft delete
  def soft_delete
    update(deleted_at: Time.current)
  end
end

# Uso
Book.all  # Solo libros no eliminados
Book.deleted  # Solo libros eliminados
Book.with_deleted  # Todos los libros
```

**Nota sobre default_scope:** Usalo con precaucion. Puede causar comportamiento inesperado ya que afecta TODAS las consultas, incluyendo asociaciones y joins.

---

## Resumen

### Scopes

- **Que son**: Consultas predefinidas y reutilizables
- **Para que sirven**: Encapsular logica de consultas SQL
- **Ventajas**: Reutilizacion, mantenibilidad, legibilidad, encadenamiento
- **Cuando usarlos**: Para cualquier consulta que uses mas de una vez

### Callbacks

- **Que son**: Metodos que se ejecutan automaticamente en el ciclo de vida del modelo
- **Para que sirven**: Automatizar acciones antes/despues de eventos
- **Tipos principales**: validation, save, create, update, destroy, commit
- **Cuando usarlos**: Normalizacion de datos, logging, notificaciones, validaciones complejas

### Regla de Oro

> "Los modelos deben encargarse de la logica de negocio relacionada con los datos. Los scopes encapsulan COMO buscamos datos, y los callbacks definen QUE pasa cuando los datos cambian."

---

## Referencias

- [Active Record Query Interface](https://guides.rubyonrails.org/active_record_querying.html)
- [Active Record Callbacks](https://guides.rubyonrails.org/active_record_callbacks.html)
- [API Documentation - Scopes](https://api.rubyonrails.org/classes/ActiveRecord/Scoping/Named/ClassMethods.html)
