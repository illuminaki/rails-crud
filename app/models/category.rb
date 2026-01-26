class Category < ApplicationRecord
  has_many :books_categories, dependent: :destroy
  has_many :books, through: :books_categories

  # ============================================
  # VALIDACIONES
  # ============================================
  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :name, length: { minimum: 2, maximum: 50 }

  # ============================================
  # CALLBACKS
  # ============================================
  # Normaliza el nombre antes de guardar
  before_save :normalize_name

  # Log después de crear
  after_create :log_creation

  # ============================================
  # SCOPES
  # ============================================

  # Scope: Categorías ordenadas alfabéticamente
  # SQL generado: SELECT * FROM categories ORDER BY name ASC
  scope :alphabetical, -> { order(name: :asc) }

  # Scope: Categorías con libros asignados
  # SQL generado: SELECT DISTINCT categories.* FROM categories
  #               INNER JOIN books_categories ON books_categories.category_id = categories.id
  scope :with_books, -> { joins(:books_categories).distinct }

  # Scope: Categorías sin libros (usando LEFT OUTER JOIN)
  # SQL generado: SELECT categories.* FROM categories
  #               LEFT OUTER JOIN books_categories ON books_categories.category_id = categories.id
  #               WHERE books_categories.id IS NULL
  scope :without_books, -> { left_outer_joins(:books_categories).where(books_categories: { id: nil }) }

  # Scope: Búsqueda por nombre
  # SQL generado: SELECT * FROM categories WHERE name ILIKE '%texto%'
  scope :search_by_name, ->(text) { where("name ILIKE ?", "%#{text}%") }

  # Scope: Categorías recientes
  # SQL generado: SELECT * FROM categories ORDER BY created_at DESC
  scope :recent, -> { order(created_at: :desc) }

  # Scope: Categorías con al menos N libros
  # SQL generado: SELECT categories.*, COUNT(books_categories.id) as books_count
  #               FROM categories LEFT JOIN books_categories ON ...
  #               GROUP BY categories.id HAVING COUNT(books_categories.id) >= ?
  scope :with_at_least_books, ->(count) {
    left_joins(:books_categories)
      .group(:id)
      .having("COUNT(books_categories.id) >= ?", count)
  }

  # Scope: Ordenadas por cantidad de libros (más populares primero)
  # SQL generado: SELECT categories.*, COUNT(books_categories.id) as books_count
  #               FROM categories LEFT JOIN books_categories ON ...
  #               GROUP BY categories.id ORDER BY books_count DESC
  scope :popular, -> {
    left_joins(:books_categories)
      .group(:id)
      .order("COUNT(books_categories.id) DESC")
  }

  # ============================================
  # MÉTODOS PÚBLICOS
  # ============================================

  # Cuenta los libros de la categoría
  def books_count
    books.count
  end

  # Verifica si la categoría tiene libros
  def has_books?
    books.any?
  end

  private

  # ============================================
  # MÉTODOS PRIVADOS (para callbacks)
  # ============================================

  # Normaliza el nombre: primera letra mayúscula, sin espacios extra
  def normalize_name
    self.name = name.strip.squeeze(" ").capitalize if name.present?
  end

  # Registra la creación de la categoría
  def log_creation
    Rails.logger.info "[CATEGORY CREATED] ID: #{id}, Name: #{name}"
  end
end
