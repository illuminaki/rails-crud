class Book < ApplicationRecord
  belongs_to :user
  has_many :books_categories, dependent: :destroy
  has_many :categories, through: :books_categories

  # ============================================
  # VALIDACIONES
  # ============================================
  validates :title, uniqueness: true
  validates :title, length: { minimum: 5, maximum: 20 }
  validates :description, length: { maximum: 10000 }
  validates :user, presence: true

  # ============================================
  # CALLBACKS
  # ============================================
  # before_validation: Se ejecuta antes de validar el modelo
  before_validation :normalize_title
  before_validation :set_default_description, on: :create

  # before_save: Se ejecuta antes de guardar (create o update)
  before_save :capitalize_author

  # after_create: Se ejecuta después de crear un nuevo registro
  after_create :log_creation

  # after_update: Se ejecuta después de actualizar un registro
  after_update :log_update, if: :saved_change_to_title?

  # after_destroy: Se ejecuta después de eliminar un registro
  after_destroy :log_destruction

  # ============================================
  # SCOPES
  # ============================================

  # Scope básico: Libros ordenados por fecha de creación (más recientes primero)
  # SQL generado: SELECT * FROM books ORDER BY created_at DESC
  scope :recent, -> { order(created_at: :desc) }

  scope :recientes, -> { order(created_at: :asc) }

  # Scope básico: Libros ordenados por fecha de creación (más antiguos primero)
  # SQL generado: SELECT * FROM books ORDER BY created_at ASC
  scope :oldest, -> { order(created_at: :asc) }

  # Scope con parámetro: Libros publicados en un año específico
  # SQL generado: SELECT * FROM books WHERE published_year = ?
  scope :published_in, ->(year) { where(published_year: year) }

  # Scope con rango: Libros publicados entre dos años
  # SQL generado: SELECT * FROM books WHERE published_year BETWEEN ? AND ?
  scope :published_between, ->(start_year, end_year) { where(published_year: start_year..end_year) }

  # Scope con búsqueda parcial: Libros cuyo título contiene un texto
  # SQL generado: SELECT * FROM books WHERE title ILIKE '%texto%'
  scope :title_contains, ->(text) { where("title ILIKE ?", "%#{text}%") }

  # Scope con búsqueda por autor
  # SQL generado: SELECT * FROM books WHERE author ILIKE '%nombre%'
  scope :by_author, ->(author_name) { where("author ILIKE ?", "%#{author_name}%") }

  # Scope para libros con descripción
  # SQL generado: SELECT * FROM books WHERE description IS NOT NULL AND description != ''
  scope :with_description, -> { where.not(description: [ nil, "" ]) }

  # Scope para libros sin descripción
  # SQL generado: SELECT * FROM books WHERE description IS NULL OR description = ''
  scope :without_description, -> { where(description: [ nil, "" ]) }

  # Scope para libros que tienen categorías asignadas
  # SQL generado: SELECT DISTINCT books.* FROM books
  #               INNER JOIN books_categories ON books_categories.book_id = books.id
  scope :with_categories, -> { joins(:books_categories).distinct }

  # Scope para libros sin categorías (usando LEFT OUTER JOIN)
  # SQL generado: SELECT books.* FROM books
  #               LEFT OUTER JOIN books_categories ON books_categories.book_id = books.id
  #               WHERE books_categories.id IS NULL
  scope :without_categories, -> { left_outer_joins(:books_categories).where(books_categories: { id: nil }) }

  # Scope para libros de un usuario específico
  # SQL generado: SELECT * FROM books WHERE user_id = ?
  scope :by_user, ->(user) { where(user: user) }

  # Scope para libros creados en los últimos N días
  # SQL generado: SELECT * FROM books WHERE created_at >= ?
  scope :created_last_days, ->(days) { where("created_at >= ?", days.days.ago) }

  # Scope para libros creados hoy
  # SQL generado: SELECT * FROM books WHERE created_at >= ? AND created_at < ?
  scope :created_today, -> { where(created_at: Date.current.all_day) }

  # Scope para libros creados esta semana
  # SQL generado: SELECT * FROM books WHERE created_at >= ? AND created_at < ?
  scope :created_this_week, -> { where(created_at: Date.current.all_week) }

  # Scope para libros creados este mes
  # SQL generado: SELECT * FROM books WHERE created_at >= ? AND created_at < ?
  scope :created_this_month, -> { where(created_at: Date.current.all_month) }

  # Scope con ordenamiento alfabético por título
  # SQL generado: SELECT * FROM books ORDER BY title ASC
  scope :alphabetical, -> { order(title: :asc) }

  # Scope para limitar resultados
  # SQL generado: SELECT * FROM books LIMIT ?
  scope :limited, ->(count) { limit(count) }

  # Scope combinado: Los 5 libros más recientes
  scope :latest_five, -> { recent.limit(5) }

  # Scope con condición compleja usando OR
  # SQL generado: SELECT * FROM books WHERE title ILIKE '%texto%' OR description ILIKE '%texto%'
  scope :search, ->(query) { where("title ILIKE :q OR description ILIKE :q OR author ILIKE :q", q: "%#{query}%") }

  # ============================================
  # MÉTODOS PÚBLICOS
  # ============================================

  # Método de clase alternativo a scope (mismo resultado, diferente sintaxis)
  def self.published_after(year)
    where("published_year > ?", year)
  end

  # Método para verificar si el libro tiene categorías
  def has_categories?
    categories.any?
  end

  # Método para obtener el nombre del autor formateado
  def formatted_author
    author.present? ? author.titleize : "Autor desconocido"
  end

  private

  # ============================================
  # MÉTODOS PRIVADOS (para callbacks)
  # ============================================

  # Normaliza el título eliminando espacios extra
  def normalize_title
    self.title = title.strip.squeeze(" ") if title.present?
  end

  # Establece una descripción por defecto si está vacía
  def set_default_description
    self.description = "Sin descripción disponible." if description.blank?
  end

  # Capitaliza el nombre del autor
  def capitalize_author
    self.author = author.titleize if author.present?
  end

  # Registra la creación del libro (para demostración)
  def log_creation
    Rails.logger.info "[BOOK CREATED] ID: #{id}, Title: #{title}, User: #{user.email}"
  end

  # Registra la actualización del título
  def log_update
    Rails.logger.info "[BOOK UPDATED] ID: #{id}, Title changed from '#{title_before_last_save}' to '#{title}'"
  end

  # Registra la eliminación del libro
  def log_destruction
    Rails.logger.info "[BOOK DESTROYED] ID: #{id}, Title: #{title}"
  end
end
