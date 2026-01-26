class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :confirmable

  has_many :books, dependent: :destroy

  # ============================================
  # VALIDACIONES
  # ============================================
  # Validación de email: solo permite emails de Gmail
  # El regex valida:
  # - Caracteres válidos antes del @: letras, números, puntos, guiones, guiones bajos
  # - Dominio exacto: @gmail.com (case insensitive)
  GMAIL_REGEX = /\A[a-zA-Z0-9._%+-]+@gmail\.com\z/i

  validate :email_must_be_gmail

  # ============================================
  # CALLBACKS
  # ============================================
  # Normaliza el email antes de guardar
  before_save :normalize_email

  # Log después de crear usuario
  after_create :log_registration

  # Log después de confirmar usuario
  after_update :log_confirmation, if: :just_confirmed?

  # ============================================
  # SCOPES
  # ============================================

  # Scope: Usuarios confirmados
  # SQL generado: SELECT * FROM users WHERE confirmed_at IS NOT NULL
  scope :confirmed, -> { where.not(confirmed_at: nil) }

  # Scope: Usuarios no confirmados
  # SQL generado: SELECT * FROM users WHERE confirmed_at IS NULL
  scope :unconfirmed, -> { where(confirmed_at: nil) }

  # Scope: Usuarios con libros
  # SQL generado: SELECT DISTINCT users.* FROM users
  #               INNER JOIN books ON books.user_id = users.id
  scope :with_books, -> { joins(:books).distinct }

  # Scope: Usuarios sin libros
  # SQL generado: SELECT users.* FROM users
  #               LEFT OUTER JOIN books ON books.user_id = users.id
  #               WHERE books.id IS NULL
  scope :without_books, -> { left_outer_joins(:books).where(books: { id: nil }) }

  # Scope: Usuarios registrados recientemente
  # SQL generado: SELECT * FROM users ORDER BY created_at DESC
  scope :recent, -> { order(created_at: :desc) }

  # Scope: Usuarios registrados en los últimos N días
  # SQL generado: SELECT * FROM users WHERE created_at >= ?
  scope :registered_last_days, ->(days) { where("created_at >= ?", days.days.ago) }

  # Scope: Usuarios registrados hoy
  # SQL generado: SELECT * FROM users WHERE created_at >= ? AND created_at < ?
  scope :registered_today, -> { where(created_at: Date.current.all_day) }

  # Scope: Búsqueda por email
  # SQL generado: SELECT * FROM users WHERE email ILIKE '%texto%'
  scope :search_by_email, ->(email) { where("email ILIKE ?", "%#{email}%") }

  # Scope: Usuarios con al menos N libros
  # SQL generado: SELECT users.*, COUNT(books.id) as books_count
  #               FROM users LEFT JOIN books ON ...
  #               GROUP BY users.id HAVING COUNT(books.id) >= ?
  scope :with_at_least_books, ->(count) {
    left_joins(:books)
      .group(:id)
      .having("COUNT(books.id) >= ?", count)
  }

  # Scope: Usuarios ordenados por cantidad de libros (más activos primero)
  # SQL generado: SELECT users.*, COUNT(books.id) as books_count
  #               FROM users LEFT JOIN books ON ...
  #               GROUP BY users.id ORDER BY books_count DESC
  scope :most_active, -> {
    left_joins(:books)
      .group(:id)
      .order("COUNT(books.id) DESC")
  }

  # ============================================
  # MÉTODOS PÚBLICOS
  # ============================================

  # Cuenta los libros del usuario
  def books_count
    books.count
  end

  # Verifica si el usuario tiene libros
  def has_books?
    books.any?
  end

  # Verifica si el usuario está confirmado
  def confirmed?
    confirmed_at.present?
  end

  private

  # ============================================
  # MÉTODOS PRIVADOS
  # ============================================

  def email_must_be_gmail
    return if email.blank? # Devise ya valida presencia

    unless email.match?(GMAIL_REGEX)
      errors.add(:email, "debe ser una dirección de Gmail válida (ejemplo@gmail.com)")
    end
  end

  # Normaliza el email a minúsculas
  def normalize_email
    self.email = email.downcase.strip if email.present?
  end

  # Registra el nuevo usuario
  def log_registration
    Rails.logger.info "[USER REGISTERED] ID: #{id}, Email: #{email}"
  end

  # Verifica si el usuario acaba de confirmar su cuenta
  def just_confirmed?
    saved_change_to_confirmed_at? && confirmed_at.present?
  end

  # Registra la confirmación del usuario
  def log_confirmation
    Rails.logger.info "[USER CONFIRMED] ID: #{id}, Email: #{email}"
  end
end
