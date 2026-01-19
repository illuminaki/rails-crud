# 06 - Configuración de Emails

## ¿Qué vamos a hacer?

Vamos a configurar el envío de correos electrónicos en Rails usando:
- **Letter Opener** para desarrollo local (emails en el navegador)
- Configuración lista para producción (comentada)
- Personalización de emails de Devise

## ¿Por qué Letter Opener?

En **desarrollo**, no queremos enviar emails reales porque:
- Necesitarías configurar un servidor SMTP
- Podrías enviar emails accidentalmente a usuarios reales
- Es más lento

**Letter Opener** abre los emails en tu navegador automáticamente.

En **producción**, usarías servicios como:
- SendGrid
- Mailgun
- Amazon SES
- Postmark

## Paso a Paso: Configurar Letter Opener

### Paso 1: Instalar Letter Opener

Añade al `Gemfile`:

```ruby
# Gemfile

group :development do
  # Preview emails in browser
  gem "letter_opener"
end
```

Instala:

```bash
bundle install
```

### Paso 2: Configurar Action Mailer para Desarrollo

Edita `config/environments/development.rb`:

```ruby
# config/environments/development.rb

Rails.application.configure do
  # ... otras configuraciones ...
  
  # Configuración de Action Mailer
  config.action_mailer.delivery_method = :letter_opener
  config.action_mailer.perform_deliveries = true
  config.action_mailer.default_url_options = { host: 'localhost', port: 3000 }
  
  # Opcional: Configuración adicional
  config.action_mailer.raise_delivery_errors = true
  config.action_mailer.perform_caching = false
end
```

**Explicación:**
- `delivery_method: :letter_opener` - Usa Letter Opener en lugar de SMTP
- `perform_deliveries: true` - Envía los emails (no los ignora)
- `default_url_options` - Necesario para generar URLs en emails
- `raise_delivery_errors: true` - Muestra errores si algo falla

### Paso 3: Probar el Envío de Emails

#### 3.1 Registrar un Usuario

1. Inicia el servidor:
```bash
bin/dev
```

2. Ve a `http://localhost:3000/users/sign_up`
3. Registra un nuevo usuario
4. El email de confirmación se abrirá automáticamente en tu navegador

#### 3.2 Verificar el Email

El email se abre en una nueva pestaña mostrando:
- Asunto: "Confirmation instructions"
- Enlace de confirmación
- Contenido del email

Click en "Confirm my account" para confirmar.

### Paso 4: Ver Emails Enviados

Letter Opener guarda los emails en `tmp/letter_opener/`.

Puedes verlos manualmente en:
```
http://localhost:3000/letter_opener
```

**Nota:** Esta ruta solo funciona si instalas la gema `letter_opener_web` (opcional).

## Personalizar Emails de Devise

### Paso 1: Generar las Vistas de Email

```bash
# Generar vistas de mailer de Devise
rails generate devise:views
```

Las vistas de email están en:
```
app/views/devise/mailer/
├── confirmation_instructions.html.erb
├── email_changed.html.erb
├── password_change.html.erb
├── reset_password_instructions.html.erb
└── unlock_instructions.html.erb
```

### Paso 2: Personalizar Email de Confirmación

Edita `app/views/devise/mailer/confirmation_instructions.html.erb`:

```erb
<!DOCTYPE html>
<html>
  <head>
    <meta content='text/html; charset=UTF-8' http-equiv='Content-Type' />
    <style>
      body {
        font-family: Arial, sans-serif;
        line-height: 1.6;
        color: #333;
        max-width: 600px;
        margin: 0 auto;
        padding: 20px;
      }
      .header {
        background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
        color: white;
        padding: 30px;
        text-align: center;
        border-radius: 10px 10px 0 0;
      }
      .content {
        background: #f7fafc;
        padding: 30px;
        border-radius: 0 0 10px 10px;
      }
      .button {
        display: inline-block;
        padding: 12px 30px;
        background: #667eea;
        color: white;
        text-decoration: none;
        border-radius: 5px;
        margin: 20px 0;
      }
      .footer {
        text-align: center;
        margin-top: 20px;
        color: #718096;
        font-size: 14px;
      }
    </style>
  </head>
  <body>
    <div class="header">
      <h1>Biblioteca</h1>
      <p>Bienvenido a nuestra comunidad</p>
    </div>
    
    <div class="content">
      <p>¡Hola <%= @email %>!</p>

      <p>Gracias por registrarte en Biblioteca. Para completar tu registro, por favor confirma tu cuenta haciendo click en el siguiente enlace:</p>

      <p style="text-align: center;">
        <%= link_to "Confirmar mi cuenta", confirmation_url(@resource, confirmation_token: @token), class: "button" %>
      </p>

      <p>Si no creaste esta cuenta, puedes ignorar este email.</p>
    </div>
    
    <div class="footer">
      <p>Este es un email automático, por favor no respondas.</p>
    </div>
  </body>
</html>
```

### Paso 3: Personalizar Email de Recuperación de Contraseña

Edita `app/views/devise/mailer/reset_password_instructions.html.erb`:

```erb
<!DOCTYPE html>
<html>
  <head>
    <meta content='text/html; charset=UTF-8' http-equiv='Content-Type' />
    <style>
      body {
        font-family: Arial, sans-serif;
        line-height: 1.6;
        color: #333;
        max-width: 600px;
        margin: 0 auto;
        padding: 20px;
      }
      .header {
        background: linear-gradient(135deg, #f093fb 0%, #f5576c 100%);
        color: white;
        padding: 30px;
        text-align: center;
        border-radius: 10px 10px 0 0;
      }
      .content {
        background: #f7fafc;
        padding: 30px;
        border-radius: 0 0 10px 10px;
      }
      .button {
        display: inline-block;
        padding: 12px 30px;
        background: #f5576c;
        color: white;
        text-decoration: none;
        border-radius: 5px;
        margin: 20px 0;
      }
      .warning {
        background: #fff3cd;
        border-left: 4px solid #ffc107;
        padding: 15px;
        margin: 20px 0;
      }
      .footer {
        text-align: center;
        margin-top: 20px;
        color: #718096;
        font-size: 14px;
      }
    </style>
  </head>
  <body>
    <div class="header">
      <h1>Recuperar Contraseña</h1>
    </div>
    
    <div class="content">
      <p>¡Hola <%= @resource.email %>!</p>

      <p>Alguien solicitó un enlace para cambiar tu contraseña. Puedes hacerlo a través del siguiente enlace:</p>

      <p style="text-align: center;">
        <%= link_to "Cambiar mi contraseña", edit_password_url(@resource, reset_password_token: @token), class: "button" %>
      </p>

      <div class="warning">
        <strong>Importante:</strong> Si no solicitaste este cambio, ignora este email. Tu contraseña no cambiará hasta que accedas al enlace y crees una nueva.
      </div>

      <p>Este enlace expirará en <strong>6 horas</strong>.</p>
    </div>
    
    <div class="footer">
      <p>Este es un email automático, por favor no respondas.</p>
    </div>
  </body>
</html>
```

### Paso 4: Configurar el Remitente

Edita `config/initializers/devise.rb`:

```ruby
# config/initializers/devise.rb

Devise.setup do |config|
  # ... otras configuraciones ...
  
  # Configurar el remitente de emails
  config.mailer_sender = 'noreply@biblioteca.com'
  
  # ... resto de configuraciones ...
end
```

## Crear un Mailer Personalizado

### Paso 1: Generar un Mailer

```bash
# Generar un mailer para notificaciones
rails generate mailer Notifications welcome
```

**¿Qué crea este comando?**
- `app/mailers/notifications_mailer.rb` - Mailer
- `app/views/notifications_mailer/welcome.html.erb` - Vista HTML
- `app/views/notifications_mailer/welcome.text.erb` - Vista texto plano

### Paso 2: Configurar el Mailer

Edita `app/mailers/notifications_mailer.rb`:

```ruby
class NotificationsMailer < ApplicationMailer
  default from: 'noreply@biblioteca.com'
  
  def welcome(user)
    @user = user
    mail(to: @user.email, subject: '¡Bienvenido a Biblioteca!')
  end
  
  def new_book_notification(user, book)
    @user = user
    @book = book
    mail(to: @user.email, subject: "Nuevo libro añadido: #{@book.title}")
  end
end
```

### Paso 3: Crear la Vista del Email

Edita `app/views/notifications_mailer/welcome.html.erb`:

```erb
<!DOCTYPE html>
<html>
  <head>
    <meta content='text/html; charset=UTF-8' http-equiv='Content-Type' />
    <style>
      body {
        font-family: Arial, sans-serif;
        line-height: 1.6;
        color: #333;
        max-width: 600px;
        margin: 0 auto;
        padding: 20px;
      }
      .header {
        background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
        color: white;
        padding: 40px;
        text-align: center;
        border-radius: 10px 10px 0 0;
      }
      .content {
        background: #ffffff;
        padding: 30px;
        border: 1px solid #e2e8f0;
      }
      .feature {
        background: #f7fafc;
        padding: 15px;
        margin: 15px 0;
        border-left: 4px solid #667eea;
      }
      .button {
        display: inline-block;
        padding: 12px 30px;
        background: #667eea;
        color: white;
        text-decoration: none;
        border-radius: 5px;
        margin: 20px 0;
      }
      .footer {
        background: #f7fafc;
        padding: 20px;
        text-align: center;
        border-radius: 0 0 10px 10px;
        color: #718096;
        font-size: 14px;
      }
    </style>
  </head>
  <body>
    <div class="header">
      <h1>¡Bienvenido a Biblioteca!</h1>
      <p>Estamos emocionados de tenerte aquí</p>
    </div>
    
    <div class="content">
      <p>¡Hola <%= @user.email %>!</p>

      <p>Gracias por unirte a nuestra comunidad de amantes de los libros. Aquí podrás:</p>

      <div class="feature">
        <strong>Descubrir libros</strong><br>
        Explora nuestra colección de libros y autores
      </div>

      <div class="feature">
        <strong>Añadir tus favoritos</strong><br>
        Comparte tus libros favoritos con la comunidad
      </div>

      <div class="feature">
        <strong>Conectar con otros lectores</strong><br>
        Descubre qué están leyendo otros usuarios
      </div>

      <p style="text-align: center;">
        <%= link_to "Explorar libros", books_url, class: "button" %>
      </p>

      <p>Si tienes alguna pregunta, no dudes en contactarnos.</p>

      <p>¡Feliz lectura!</p>
    </div>
    
    <div class="footer">
      <p>© <%= Time.current.year %> Biblioteca. Todos los derechos reservados.</p>
      <p>Este es un email automático, por favor no respondas.</p>
    </div>
  </body>
</html>
```

### Paso 4: Enviar el Email

Puedes enviar el email desde:

#### Opción 1: Callback en el Modelo

Edita `app/models/user.rb`:

```ruby
class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :confirmable
  
  has_many :books, dependent: :destroy
  
  # Enviar email de bienvenida después de confirmar
  after_commit :send_welcome_email, on: :create
  
  private
  
  def send_welcome_email
    NotificationsMailer.welcome(self).deliver_later
  end
end
```

**¿Qué hace `deliver_later`?**
- Envía el email en segundo plano (asíncrono)
- Usa Active Job (requiere configurar un backend como Sidekiq en producción)
- Alternativa: `deliver_now` (síncrono, más lento)

#### Opción 2: Desde el Controlador

```ruby
# En cualquier controlador
NotificationsMailer.welcome(current_user).deliver_now
```

#### Opción 3: Desde la Consola

```bash
rails console
```

```ruby
user = User.first
NotificationsMailer.welcome(user).deliver_now
```

## Configuración para Producción

### Opción 1: SendGrid

Añade al `Gemfile`:

```ruby
gem 'sendgrid-ruby'
```

Edita `config/environments/production.rb`:

```ruby
# config/environments/production.rb

Rails.application.configure do
  # ... otras configuraciones ...
  
  config.action_mailer.delivery_method = :smtp
  config.action_mailer.perform_deliveries = true
  config.action_mailer.default_url_options = { host: 'tudominio.com' }
  
  config.action_mailer.smtp_settings = {
    address: 'smtp.sendgrid.net',
    port: 587,
    domain: 'tudominio.com',
    user_name: ENV['SENDGRID_USERNAME'],
    password: ENV['SENDGRID_PASSWORD'],
    authentication: :plain,
    enable_starttls_auto: true
  }
end
```

### Opción 2: Mailgun

```ruby
# config/environments/production.rb

config.action_mailer.delivery_method = :smtp
config.action_mailer.smtp_settings = {
  address: 'smtp.mailgun.org',
  port: 587,
  domain: 'tudominio.com',
  user_name: ENV['MAILGUN_SMTP_LOGIN'],
  password: ENV['MAILGUN_SMTP_PASSWORD'],
  authentication: :plain,
  enable_starttls_auto: true
}
```

### Opción 3: Gmail (Solo para testing)

```ruby
# config/environments/production.rb

config.action_mailer.delivery_method = :smtp
config.action_mailer.smtp_settings = {
  address: 'smtp.gmail.com',
  port: 587,
  domain: 'gmail.com',
  user_name: ENV['GMAIL_USERNAME'],
  password: ENV['GMAIL_APP_PASSWORD'],  # Usa App Password, no tu contraseña normal
  authentication: :plain,
  enable_starttls_auto: true
}
```

**Nota:** Gmail tiene límites de envío y no es recomendado para producción.

## Variables de Entorno

Crea un archivo `.env` (añádelo a `.gitignore`):

```bash
# .env

SENDGRID_USERNAME=tu_usuario
SENDGRID_PASSWORD=tu_password
```

Añade la gema `dotenv-rails`:

```ruby
# Gemfile

group :development, :test do
  gem 'dotenv-rails'
end
```

```bash
bundle install
```

## Previsualizar Emails en Desarrollo

### Opción: Rails Email Preview

Crea `test/mailers/previews/notifications_mailer_preview.rb`:

```ruby
class NotificationsMailerPreview < ActionMailer::Preview
  def welcome
    user = User.first || User.new(email: 'ejemplo@test.com')
    NotificationsMailer.welcome(user)
  end
  
  def new_book_notification
    user = User.first || User.new(email: 'ejemplo@test.com')
    book = Book.first || Book.new(title: 'Libro de Ejemplo', author: Author.first)
    NotificationsMailer.new_book_notification(user, book)
  end
end
```

Accede a:
```
http://localhost:3000/rails/mailers/notifications_mailer/welcome
```

## Checklist de Verificación

- [ ] Letter Opener instalado
- [ ] Action Mailer configurado en development
- [ ] Emails de Devise se abren en el navegador
- [ ] Emails personalizados con estilos
- [ ] Mailer personalizado creado
- [ ] Email de bienvenida funciona
- [ ] Configuración de producción lista (comentada)
- [ ] Variables de entorno configuradas

## Errores Comunes

### Email no se abre en el navegador
```ruby
# Verifica config/environments/development.rb
config.action_mailer.delivery_method = :letter_opener
config.action_mailer.perform_deliveries = true
```

### "Missing host to link to!"
```ruby
# Añade en config/environments/development.rb
config.action_mailer.default_url_options = { host: 'localhost', port: 3000 }
```

### Email se envía pero no se ve
```bash
# Revisa tmp/letter_opener/
ls tmp/letter_opener/
```

### Estilos no se aplican en el email
- Los emails tienen soporte limitado de CSS
- Usa estilos inline o en `<style>` en el `<head>`
- Evita CSS moderno (flexbox, grid)

## Próximos Pasos

¡Perfecto! Ahora puedes enviar emails en tu aplicación.

**Siguiente:** [07 - Ejemplo Completo](07-complete-example.md) - Integraremos todo en una aplicación completa.

## Conceptos Aprendidos

- Configuración de Action Mailer
- Letter Opener para desarrollo
- Personalización de emails de Devise
- Creación de mailers personalizados
- Vistas de email con HTML/CSS
- `deliver_now` vs `deliver_later`
- Configuración para producción (SMTP)
- Variables de entorno
- Email previews

---

**Comandos Resumen:**
```bash
# Instalar Letter Opener
bundle add letter_opener --group development

# Generar mailer
rails generate mailer Notifications welcome

# Probar en consola
rails console
user = User.first
NotificationsMailer.welcome(user).deliver_now

# Ver previews
# http://localhost:3000/rails/mailers
```
