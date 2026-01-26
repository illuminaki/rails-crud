# 08 - Validaciones: Guía Completa

## ¿Qué vamos a aprender?

Las validaciones son reglas que aseguran que los datos guardados en tu base de datos sean correctos y consistentes. En este capítulo aprenderás:

- Validaciones básicas de Rails
- Todas las opciones disponibles
- Validaciones personalizadas (custom)
- Validaciones condicionales
- Mensajes de error personalizados
- Mejores prácticas

## ¿Por qué son importantes las validaciones?

```
Usuario envía formulario
        ↓
    Validaciones ← Si falla → Muestra errores al usuario
        ↓
    Si pasa
        ↓
    Guarda en BD
```

**Sin validaciones:**
- Datos inconsistentes en la BD
- Errores difíciles de rastrear
- Posibles vulnerabilidades de seguridad
- Mala experiencia de usuario

## Validaciones Básicas de Rails

### presence - Campo Obligatorio

```ruby
class Book < ApplicationRecord
  validates :title, presence: true
  validates :author, presence: true
end
```

**¿Qué hace?**
- Verifica que el campo no esté vacío
- Rechaza `nil`, `""` (string vacío), y strings con solo espacios

**Ejemplo de uso:**
```ruby
book = Book.new(title: "")
book.valid?           # => false
book.errors[:title]   # => ["can't be blank"]
```

### uniqueness - Valor Único

```ruby
class User < ApplicationRecord
  validates :email, uniqueness: true
  
  # Case insensitive (ignora mayúsculas/minúsculas)
  validates :email, uniqueness: { case_sensitive: false }
  
  # Único dentro de un scope
  validates :name, uniqueness: { scope: :company_id }
end
```

**Opciones:**
- `case_sensitive: false` - "Email@test.com" = "email@test.com"
- `scope: :field` - Único dentro de ese campo (ej: nombre único por empresa)
- `message:` - Mensaje personalizado

**Ejemplo práctico:**
```ruby
class Book < ApplicationRecord
  # ISBN único globalmente
  validates :isbn, uniqueness: true, allow_blank: true
  
  # Título único por autor
  validates :title, uniqueness: { scope: :author_id, 
                                   message: "ya existe un libro con este título para este autor" }
end
```

### length - Longitud del Texto

```ruby
class Post < ApplicationRecord
  validates :title, length: { minimum: 5 }
  validates :body, length: { maximum: 10000 }
  validates :password, length: { in: 8..128 }
  validates :username, length: { is: 8 }  # Exactamente 8 caracteres
end
```

**Opciones completas:**
```ruby
validates :bio, length: {
  minimum: 10,
  maximum: 500,
  too_short: "debe tener al menos %{count} caracteres",
  too_long: "debe tener máximo %{count} caracteres"
}
```

### numericality - Valores Numéricos

```ruby
class Product < ApplicationRecord
  validates :price, numericality: true
  validates :quantity, numericality: { only_integer: true }
  validates :age, numericality: { greater_than: 0 }
  validates :discount, numericality: { less_than_or_equal_to: 100 }
end
```

**Todas las opciones:**
```ruby
validates :number, numericality: {
  only_integer: true,           # Solo enteros
  greater_than: 0,              # > 0
  greater_than_or_equal_to: 1,  # >= 1
  less_than: 100,               # < 100
  less_than_or_equal_to: 99,    # <= 99
  equal_to: 50,                 # == 50
  other_than: 0,                # != 0
  odd: true,                    # Número impar
  even: true,                   # Número par
  in: 1..10                     # Entre 1 y 10
}
```

**Ejemplo práctico:**
```ruby
class Book < ApplicationRecord
  validates :pages, numericality: { 
    only_integer: true,
    greater_than: 0,
    less_than_or_equal_to: 10000,
    message: "debe ser un número entre 1 y 10,000"
  }, allow_nil: true
  
  validates :published_year, numericality: {
    only_integer: true,
    greater_than_or_equal_to: 1450,  # Primera imprenta
    less_than_or_equal_to: -> { Date.current.year },  # No en el futuro
    message: "debe ser un año válido"
  }, allow_nil: true
end
```

### format - Formato con Expresión Regular

```ruby
class User < ApplicationRecord
  # Solo letras
  validates :name, format: { with: /\A[a-zA-Z]+\z/, 
                             message: "solo permite letras" }
  
  # Email válido (Rails tiene constante)
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  
  # Rechazar ciertos patrones
  validates :username, format: { without: /\s/, 
                                  message: "no puede contener espacios" }
end
```

**Patrones útiles:**
```ruby
# Solo letras y espacios (nombres)
/\A[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]+\z/

# Alfanumérico
/\A[a-zA-Z0-9]+\z/

# Teléfono (10 dígitos)
/\A\d{10}\z/

# URL
/\A(http|https):\/\/[a-z0-9]+([\-\.]{1}[a-z0-9]+)*\.[a-z]{2,5}(:[0-9]{1,5})?(\/.*)?\z/ix

# Código postal Colombia 
/\A\d{6}\z/

# ISBN-13
/\A97[89]\d{10}\z/
```

### inclusion / exclusion - Lista de Valores

```ruby
class Order < ApplicationRecord
  # El estado debe ser uno de estos valores
  validates :status, inclusion: { 
    in: %w[pending processing shipped delivered cancelled],
    message: "%{value} no es un estado válido"
  }
  
  # El rol NO puede ser estos valores
  validates :role, exclusion: { 
    in: %w[admin superadmin],
    message: "no puedes asignarte ese rol"
  }
end
```

**Con proc dinámico:**
```ruby
class Event < ApplicationRecord
  validates :date, inclusion: {
    in: -> { Date.today..1.year.from_now },
    message: "debe ser una fecha futura dentro del próximo año"
  }
end
```

### confirmation - Confirmación de Campo

```ruby
class User < ApplicationRecord
  validates :email, confirmation: true
  validates :email_confirmation, presence: true
  
  validates :password, confirmation: true
  validates :password_confirmation, presence: true
end
```

**En el formulario:**
```erb
<%= form.text_field :email %>
<%= form.text_field :email_confirmation %>
```

### acceptance - Checkbox de Aceptación

```ruby
class User < ApplicationRecord
  validates :terms_of_service, acceptance: true
  validates :age_confirmation, acceptance: { message: "debes confirmar que eres mayor de edad" }
end
```

**En el formulario:**
```erb
<%= form.check_box :terms_of_service %>
<%= form.label :terms_of_service, "Acepto los términos y condiciones" %>
```

## Opciones Comunes para Validaciones

### allow_nil y allow_blank

```ruby
class Book < ApplicationRecord
  # Permite nil pero valida si hay valor
  validates :isbn, uniqueness: true, allow_nil: true
  
  # Permite nil Y string vacío
  validates :subtitle, length: { minimum: 5 }, allow_blank: true
end
```

**Diferencia:**
- `allow_nil: true` - Solo permite `nil`
- `allow_blank: true` - Permite `nil`, `""`, `"   "`

### on - Cuándo Ejecutar

```ruby
class User < ApplicationRecord
  # Solo al crear
  validates :email, presence: true, on: :create
  
  # Solo al actualizar
  validates :password, presence: true, on: :update
  
  # En acciones específicas
  validates :approved, presence: true, on: :publish
end
```

**Uso de contexto personalizado:**
```ruby
user.valid?(:publish)  # Ejecuta validaciones con on: :publish
user.save(context: :publish)
```

### if / unless - Validaciones Condicionales

```ruby
class Book < ApplicationRecord
  # Con símbolo (método)
  validates :isbn, presence: true, if: :published?
  
  # Con proc
  validates :pages, presence: true, if: -> { published? && physical_format? }
  
  # Múltiples condiciones
  validates :price, presence: true, if: :for_sale?, unless: :free?
  
  # Método que retorna boolean
  def published?
    status == 'published'
  end
  
  def for_sale?
    !free?
  end
end
```

**Ejemplo avanzado:**
```ruby
class User < ApplicationRecord
  validates :phone, presence: true, if: :phone_required?
  validates :address, presence: true, if: :address_required?
  
  private
  
  def phone_required?
    role == 'delivery' || two_factor_enabled?
  end
  
  def address_required?
    orders.any? || subscription.present?
  end
end
```

## Validaciones Personalizadas (Custom)

### Método de Validación

```ruby
class Book < ApplicationRecord
  validate :publication_date_cannot_be_in_future
  validate :isbn_format_valid
  
  private
  
  def publication_date_cannot_be_in_future
    if published_date.present? && published_date > Date.current
      errors.add(:published_date, "no puede ser en el futuro")
    end
  end
  
  def isbn_format_valid
    return if isbn.blank?
    
    # ISBN-10 o ISBN-13
    unless isbn.match?(/\A(\d{10}|\d{13}|97[89]\d{10})\z/)
      errors.add(:isbn, "debe ser un ISBN-10 o ISBN-13 válido")
    end
  end
end
```

### Validación con Múltiples Campos

```ruby
class Event < ApplicationRecord
  validate :end_date_after_start_date
  validate :price_consistency
  
  private
  
  def end_date_after_start_date
    return if start_date.blank? || end_date.blank?
    
    if end_date <= start_date
      errors.add(:end_date, "debe ser posterior a la fecha de inicio")
    end
  end
  
  def price_consistency
    if discount_price.present? && price.present?
      if discount_price >= price
        errors.add(:discount_price, "debe ser menor que el precio original")
      end
    end
  end
end
```

### Clase de Validador Custom

Para validaciones reutilizables, crea un validador:

```ruby
# app/validators/email_domain_validator.rb
class EmailDomainValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    return if value.blank?
    
    allowed_domains = options[:domains] || ['gmail.com', 'outlook.com']
    domain = value.split('@').last
    
    unless allowed_domains.include?(domain)
      record.errors.add(attribute, options[:message] || "debe ser de un dominio permitido: #{allowed_domains.join(', ')}")
    end
  end
end

# Uso en modelo
class User < ApplicationRecord
  validates :email, email_domain: { domains: ['company.com', 'company.org'] }
end
```

### Validador de Tipo

```ruby
# app/validators/future_date_validator.rb
class FutureDateValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    return if value.blank?
    
    min_days = options[:min_days] || 0
    
    if value < Date.current + min_days.days
      message = options[:message] || "debe ser al menos #{min_days} días en el futuro"
      record.errors.add(attribute, message)
    end
  end
end

# Uso
class Reservation < ApplicationRecord
  validates :check_in, future_date: { min_days: 1 }
  validates :check_out, future_date: { min_days: 2 }
end
```

### Validador de Modelo Completo

```ruby
# app/validators/reservation_validator.rb
class ReservationValidator < ActiveModel::Validator
  def validate(record)
    validate_date_range(record)
    validate_capacity(record)
    validate_availability(record)
  end
  
  private
  
  def validate_date_range(record)
    return if record.check_in.blank? || record.check_out.blank?
    
    if record.check_out <= record.check_in
      record.errors.add(:check_out, "debe ser después del check-in")
    end
    
    if (record.check_out - record.check_in).to_i > 30
      record.errors.add(:base, "La estadía no puede exceder 30 días")
    end
  end
  
  def validate_capacity(record)
    return if record.room.blank? || record.guests.blank?
    
    if record.guests > record.room.capacity
      record.errors.add(:guests, "excede la capacidad de la habitación (#{record.room.capacity})")
    end
  end
  
  def validate_availability(record)
    return if record.room.blank? || record.check_in.blank?
    
    conflicts = Reservation.where(room: record.room)
                           .where.not(id: record.id)
                           .where("check_in < ? AND check_out > ?", record.check_out, record.check_in)
    
    if conflicts.exists?
      record.errors.add(:base, "La habitación no está disponible en esas fechas")
    end
  end
end

# Uso en el modelo
class Reservation < ApplicationRecord
  validates_with ReservationValidator
end
```

## Mensajes de Error Personalizados

### En la Validación

```ruby
class User < ApplicationRecord
  validates :email, presence: { message: "es obligatorio" }
  validates :age, numericality: { 
    greater_than: 18, 
    message: "debes ser mayor de 18 años" 
  }
end
```

### Variables Disponibles en Mensajes

```ruby
validates :name, length: { 
  minimum: 3,
  message: "debe tener al menos %{count} caracteres (tiene %{value})"
}

# Variables disponibles:
# %{value}     - Valor actual del campo
# %{attribute} - Nombre del atributo
# %{model}     - Nombre del modelo
# %{count}     - El número usado en validaciones (min, max, etc.)
```

### Archivo de Localización (I18n)

```yaml
# config/locales/es.yml
es:
  activerecord:
    errors:
      models:
        book:
          attributes:
            title:
              blank: "El título es obligatorio"
              too_short: "El título debe tener al menos %{count} caracteres"
            isbn:
              taken: "Este ISBN ya está registrado"
      messages:
        blank: "no puede estar vacío"
        taken: "ya está en uso"
        invalid: "no es válido"
        too_short: "es demasiado corto (mínimo %{count} caracteres)"
        too_long: "es demasiado largo (máximo %{count} caracteres)"
```

## Trabajando con Errores

### Verificar Validez

```ruby
book = Book.new(title: "")

book.valid?      # => false (ejecuta validaciones)
book.invalid?    # => true

book.errors.any? # => true
book.errors.empty? # => false
```

### Acceder a Errores

```ruby
book = Book.new(title: "")
book.valid?

# Todos los errores
book.errors.full_messages
# => ["Title can't be blank", "Author can't be blank"]

# Errores de un campo específico
book.errors[:title]
# => ["can't be blank"]

# Primer error de un campo
book.errors[:title].first
# => "can't be blank"

# Añadir errores manualmente
book.errors.add(:base, "Error general del libro")
book.errors.add(:title, "Mensaje personalizado")

# Verificar si hay error en un campo
book.errors.include?(:title)  # => true
book.errors.has_key?(:title)  # => true

# Número de errores
book.errors.count  # => 2
book.errors.size   # => 2
```

### Mostrar Errores en Vistas

```erb
<% if @book.errors.any? %>
  <div class="bg-red-100 border-l-4 border-red-500 text-red-700 p-4 rounded mb-6">
    <h3 class="font-bold mb-2">
      <%= pluralize(@book.errors.count, "error") %> impidieron guardar:
    </h3>
    <ul class="list-disc list-inside">
      <% @book.errors.full_messages.each do |message| %>
        <li><%= message %></li>
      <% end %>
    </ul>
  </div>
<% end %>
```

**Mostrar error junto al campo:**
```erb
<div class="mb-4">
  <%= form.label :title, class: "block text-sm font-medium text-gray-700" %>
  <%= form.text_field :title, class: "w-full px-3 py-2 border rounded-md #{@book.errors[:title].any? ? 'border-red-500' : 'border-gray-300'}" %>
  <% if @book.errors[:title].any? %>
    <p class="mt-1 text-sm text-red-600"><%= @book.errors[:title].first %></p>
  <% end %>
</div>
```

## Validaciones y Callbacks

### Orden de Ejecución

```
1. before_validation
2. validates (todas las validaciones)
3. after_validation
4. before_save / before_create / before_update
5. around_save / around_create / around_update
6. after_save / after_create / after_update
```

### Ejemplo Práctico

```ruby
class User < ApplicationRecord
  before_validation :normalize_email
  before_validation :generate_username, on: :create
  
  validates :email, presence: true, uniqueness: true
  validates :username, presence: true, uniqueness: true
  
  after_validation :log_errors, if: -> { errors.any? }
  
  private
  
  def normalize_email
    self.email = email.downcase.strip if email.present?
  end
  
  def generate_username
    return if username.present?
    
    base = email.split('@').first if email.present?
    base ||= "user"
    
    self.username = "#{base}_#{SecureRandom.hex(4)}"
  end
  
  def log_errors
    Rails.logger.warn "Validación fallida para User: #{errors.full_messages.join(', ')}"
  end
end
```

## Saltarse Validaciones (con cuidado)

A veces necesitas guardar sin validar:

```ruby
# Guardar sin validaciones
book.save(validate: false)

# Actualizar atributo sin validaciones
book.update_attribute(:status, 'archived')

# Actualizar atributos específicos
book.update_columns(status: 'archived', updated_at: Time.current)
```

**Advertencia:** Usar con extremo cuidado. Puede corromper datos.

## Checklist de Mejores Prácticas

- [ ] Validar todos los campos obligatorios
- [ ] Usar mensajes de error claros y útiles para el usuario
- [ ] Validar formatos de email, teléfono, URLs
- [ ] Usar `allow_blank` o `allow_nil` para campos opcionales
- [ ] Implementar validaciones custom para lógica de negocio
- [ ] Crear validadores reutilizables para patrones comunes
- [ ] Usar I18n para mensajes de error localizados
- [ ] Probar validaciones con tests unitarios
- [ ] No duplicar validaciones que ya existen en la BD
- [ ] Considerar validaciones a nivel de BD para datos críticos

## Próximos Pasos

Ahora que dominas las validaciones, continúa con:

**Siguiente:** [09 - Controladores y Rutas](09-controllers-routes.md)

---

**Resumen de Validaciones:**
```ruby
class Book < ApplicationRecord
  # Básicas
  validates :title, presence: true
  validates :isbn, uniqueness: true, allow_blank: true
  validates :title, length: { minimum: 1, maximum: 200 }
  validates :pages, numericality: { greater_than: 0 }, allow_nil: true
  validates :status, inclusion: { in: %w[draft published] }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  
  # Condicionales
  validates :price, presence: true, if: :for_sale?
  
  # Custom
  validate :publication_date_cannot_be_in_future
  
  private
  
  def publication_date_cannot_be_in_future
    if published_date.present? && published_date > Date.current
      errors.add(:published_date, "no puede ser en el futuro")
    end
  end
end
```
