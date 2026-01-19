# 04 - Autenticación con Devise

## ¿Qué vamos a hacer?

Vamos a implementar un sistema completo de autenticación usando **Devise**, que incluye:
- Registro de usuarios
- Login/Logout
- Recuperación de contraseña
- Confirmación de email
- Protección de rutas

## ¿Qué es Devise?

**Devise** es la gema más popular para autenticación en Rails. Proporciona:
- Sistema de usuarios completo
- Encriptación de contraseñas
- Sesiones seguras
- Recuperación de contraseña
- Confirmación por email
- Y mucho más...

### ¿Por qué Devise?

- Muy probado y seguro
- Fácil de configurar
- Altamente personalizable
- Ampliamente usado en la industria
- Excelente documentación

## Paso a Paso: Implementar Devise

### Paso 1: Instalar Devise

Añade Devise al `Gemfile`:

```ruby
# Gemfile

# Authentication
gem 'devise'
```

Instala la gema:

```bash
bundle install
```

### Paso 2: Configurar Devise

```bash
# Generar archivos de configuración de Devise
rails generate devise:install
```

**¿Qué hace este comando?**

Crea:
- `config/initializers/devise.rb` - Configuración de Devise
- `config/locales/devise.en.yml` - Traducciones (inglés)

**Salida del comando:**

```
===============================================================================

Depending on your application's configuration some manual setup may be required:

  1. Ensure you have defined default url options in your environments files. Here
     is an example of default_url_options appropriate for a development environment
     in config/environments/development.rb:

       config.action_mailer.default_url_options = { host: 'localhost', port: 3000 }

     In production, :host should be set to the actual host of your application.

     * Required for all applications. *

  2. Ensure you have defined root_url to *something* in your config/routes.rb.
     For example:

       root to: "home#index"

     * Not required for API-only Applications *

  3. Ensure you have flash messages in app/views/layouts/application.html.erb.
     For example:

       <p class="notice"><%= notice %></p>
       <p class="alert"><%= alert %></p>

     * Not required for API-only Applications *

  4. You can copy Devise views (for customization) to your app by running:

       rails g devise:views

     * Not required *

===============================================================================
```

### Paso 3: Configurar Action Mailer

Edita `config/environments/development.rb`:

```ruby
# config/environments/development.rb

Rails.application.configure do
  # ... otras configuraciones ...
  
  # Configuración de Action Mailer para Devise
  config.action_mailer.default_url_options = { host: 'localhost', port: 3000 }
  
  # Configuración para Letter Opener (veremos emails en el navegador)
  config.action_mailer.delivery_method = :letter_opener
  config.action_mailer.perform_deliveries = true
end
```

**¿Por qué esta configuración?**
- `default_url_options` - Devise necesita saber el host para generar URLs en emails
- `delivery_method: :letter_opener` - Los emails se abren en el navegador (desarrollo)

### Paso 4: Generar el Modelo User

```bash
# Generar modelo User con Devise
rails generate devise User
```

**¿Qué hace este comando?**

Crea:
- `app/models/user.rb` - Modelo User con Devise
- `db/migrate/XXXXXX_devise_create_users.rb` - Migración
- `config/routes.rb` - Añade rutas de Devise

Revisa la migración generada `db/migrate/XXXXXX_devise_create_users.rb`:

```ruby
class DeviseCreateUsers < ActiveRecord::Migration[7.2]
  def change
    create_table :users do |t|
      ## Database authenticatable
      t.string :email,              null: false, default: ""
      t.string :encrypted_password, null: false, default: ""

      ## Recoverable
      t.string   :reset_password_token
      t.datetime :reset_password_sent_at

      ## Rememberable
      t.datetime :remember_created_at

      ## Trackable
      # t.integer  :sign_in_count, default: 0, null: false
      # t.datetime :current_sign_in_at
      # t.datetime :last_sign_in_at
      # t.string   :current_sign_in_ip
      # t.string   :last_sign_in_ip

      ## Confirmable
      # t.string   :confirmation_token
      # t.datetime :confirmed_at
      # t.datetime :confirmation_sent_at
      # t.string   :unconfirmed_email # Only if using reconfirmable

      ## Lockable
      # t.integer  :failed_attempts, default: 0, null: false # Only if lock strategy is :failed_attempts
      # t.string   :unlock_token # Only if unlock strategy is :email or :both
      # t.datetime :locked_at

      t.timestamps null: false
    end

    add_index :users, :email,                unique: true
    add_index :users, :reset_password_token, unique: true
    # add_index :users, :confirmation_token,   unique: true
    # add_index :users, :unlock_token,         unique: true
  end
end
```

**Módulos de Devise explicados:**

| Módulo | Función |
|--------|---------|
| `database_authenticatable` | Login con email/password |
| `recoverable` | Recuperar contraseña |
| `rememberable` | "Recordarme" en login |
| `trackable` | Rastrear logins (IP, fecha) |
| `confirmable` | Confirmar email antes de usar cuenta |
| `lockable` | Bloquear cuenta tras X intentos fallidos |

**Para este tutorial, habilitaremos `confirmable`:**

Descomenta las líneas de confirmable en la migración:

```ruby
## Confirmable
t.string   :confirmation_token
t.datetime :confirmed_at
t.datetime :confirmation_sent_at
t.string   :unconfirmed_email

# Al final del archivo
add_index :users, :confirmation_token, unique: true
```

### Paso 5: Actualizar el Modelo User

Edita `app/models/user.rb`:

```ruby
class User < ApplicationRecord
  # Módulos de Devise
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :confirmable
  
  # Validaciones adicionales
  validates :email, presence: true, uniqueness: true
  
  # Asociaciones (las crearemos después)
  # has_many :books, dependent: :destroy
end
```

**¿Qué hace cada módulo?**
- `:database_authenticatable` - Permite login con email/password
- `:registerable` - Permite registro de nuevos usuarios
- `:recoverable` - Permite recuperar contraseña
- `:rememberable` - Permite "recordarme"
- `:validatable` - Valida email y password automáticamente
- `:confirmable` - Requiere confirmación de email

### Paso 6: Ejecutar la Migración

```bash
rails db:migrate
```

### Paso 7: Generar las Vistas de Devise

```bash
# Generar vistas de Devise para personalizarlas
rails generate devise:views
```

**¿Qué hace este comando?**

Crea vistas en `app/views/devise/`:

```
app/views/devise/
├── confirmations/
│   └── new.html.erb          # Reenviar confirmación
├── passwords/
│   ├── new.html.erb          # Solicitar reset de password
│   └── edit.html.erb         # Cambiar password
├── registrations/
│   ├── new.html.erb          # Registro
│   └── edit.html.erb         # Editar perfil
├── sessions/
│   └── new.html.erb          # Login
└── shared/
    ├── _error_messages.html.erb
    └── _links.html.erb
```

### Paso 8: Personalizar las Vistas con Tailwind

#### 8.1 Vista de Login

Reemplaza `app/views/devise/sessions/new.html.erb`:

```erb
<div class="min-h-screen flex items-center justify-center bg-gray-50 py-12 px-4 sm:px-6 lg:px-8">
  <div class="max-w-md w-full space-y-8">
    <div>
      <h2 class="mt-6 text-center text-3xl font-extrabold text-gray-900">
        Iniciar Sesión
      </h2>
    </div>
    
    <%= form_for(resource, as: resource_name, url: session_path(resource_name), html: { class: "mt-8 space-y-6" }) do |f| %>
      <div class="rounded-md shadow-sm space-y-4">
        <div>
          <%= f.label :email, "Email", class: "block text-sm font-medium text-gray-700 mb-2" %>
          <%= f.email_field :email, autofocus: true, autocomplete: "email", class: "appearance-none rounded-md relative block w-full px-3 py-2 border border-gray-300 placeholder-gray-500 text-gray-900 focus:outline-none focus:ring-blue-500 focus:border-blue-500 focus:z-10 sm:text-sm" %>
        </div>
        
        <div>
          <%= f.label :password, "Contraseña", class: "block text-sm font-medium text-gray-700 mb-2" %>
          <%= f.password_field :password, autocomplete: "current-password", class: "appearance-none rounded-md relative block w-full px-3 py-2 border border-gray-300 placeholder-gray-500 text-gray-900 focus:outline-none focus:ring-blue-500 focus:border-blue-500 focus:z-10 sm:text-sm" %>
        </div>
      </div>

      <% if devise_mapping.rememberable? %>
        <div class="flex items-center">
          <%= f.check_box :remember_me, class: "h-4 w-4 text-blue-600 focus:ring-blue-500 border-gray-300 rounded" %>
          <%= f.label :remember_me, "Recordarme", class: "ml-2 block text-sm text-gray-900" %>
        </div>
      <% end %>

      <div>
        <%= f.submit "Iniciar Sesión", class: "group relative w-full flex justify-center py-2 px-4 border border-transparent text-sm font-medium rounded-md text-white bg-blue-600 hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 cursor-pointer" %>
      </div>
    <% end %>

    <div class="text-sm text-center space-y-2">
      <%= link_to "¿Olvidaste tu contraseña?", new_password_path(resource_name), class: "font-medium text-blue-600 hover:text-blue-500 block" %>
      <%= link_to "¿No tienes cuenta? Regístrate", new_registration_path(resource_name), class: "font-medium text-blue-600 hover:text-blue-500 block" %>
      <%= link_to "¿No recibiste el email de confirmación?", new_confirmation_path(resource_name), class: "font-medium text-blue-600 hover:text-blue-500 block" %>
    </div>
  </div>
</div>
```

#### 8.2 Vista de Registro

Reemplaza `app/views/devise/registrations/new.html.erb`:

```erb
<div class="min-h-screen flex items-center justify-center bg-gray-50 py-12 px-4 sm:px-6 lg:px-8">
  <div class="max-w-md w-full space-y-8">
    <div>
      <h2 class="mt-6 text-center text-3xl font-extrabold text-gray-900">
        Crear Cuenta
      </h2>
    </div>
    
    <%= form_for(resource, as: resource_name, url: registration_path(resource_name), html: { class: "mt-8 space-y-6" }) do |f| %>
      <%= render "devise/shared/error_messages", resource: resource %>

      <div class="rounded-md shadow-sm space-y-4">
        <div>
          <%= f.label :email, "Email", class: "block text-sm font-medium text-gray-700 mb-2" %>
          <%= f.email_field :email, autofocus: true, autocomplete: "email", class: "appearance-none rounded-md relative block w-full px-3 py-2 border border-gray-300 placeholder-gray-500 text-gray-900 focus:outline-none focus:ring-blue-500 focus:border-blue-500 focus:z-10 sm:text-sm" %>
        </div>

        <div>
          <%= f.label :password, "Contraseña", class: "block text-sm font-medium text-gray-700 mb-2" %>
          <%= f.password_field :password, autocomplete: "new-password", class: "appearance-none rounded-md relative block w-full px-3 py-2 border border-gray-300 placeholder-gray-500 text-gray-900 focus:outline-none focus:ring-blue-500 focus:border-blue-500 focus:z-10 sm:text-sm" %>
          <% if @minimum_password_length %>
            <p class="mt-1 text-sm text-gray-500">Mínimo <%= @minimum_password_length %> caracteres</p>
          <% end %>
        </div>

        <div>
          <%= f.label :password_confirmation, "Confirmar Contraseña", class: "block text-sm font-medium text-gray-700 mb-2" %>
          <%= f.password_field :password_confirmation, autocomplete: "new-password", class: "appearance-none rounded-md relative block w-full px-3 py-2 border border-gray-300 placeholder-gray-500 text-gray-900 focus:outline-none focus:ring-blue-500 focus:border-blue-500 focus:z-10 sm:text-sm" %>
        </div>
      </div>

      <div>
        <%= f.submit "Registrarse", class: "group relative w-full flex justify-center py-2 px-4 border border-transparent text-sm font-medium rounded-md text-white bg-blue-600 hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 cursor-pointer" %>
      </div>
    <% end %>

    <div class="text-sm text-center">
      <%= link_to "¿Ya tienes cuenta? Inicia sesión", new_session_path(resource_name), class: "font-medium text-blue-600 hover:text-blue-500" %>
    </div>
  </div>
</div>
```

#### 8.3 Vista de Recuperar Contraseña

Reemplaza `app/views/devise/passwords/new.html.erb`:

```erb
<div class="min-h-screen flex items-center justify-center bg-gray-50 py-12 px-4 sm:px-6 lg:px-8">
  <div class="max-w-md w-full space-y-8">
    <div>
      <h2 class="mt-6 text-center text-3xl font-extrabold text-gray-900">
        Recuperar Contraseña
      </h2>
      <p class="mt-2 text-center text-sm text-gray-600">
        Te enviaremos un email con instrucciones
      </p>
    </div>
    
    <%= form_for(resource, as: resource_name, url: password_path(resource_name), html: { method: :post, class: "mt-8 space-y-6" }) do |f| %>
      <%= render "devise/shared/error_messages", resource: resource %>

      <div>
        <%= f.label :email, "Email", class: "block text-sm font-medium text-gray-700 mb-2" %>
        <%= f.email_field :email, autofocus: true, autocomplete: "email", class: "appearance-none rounded-md relative block w-full px-3 py-2 border border-gray-300 placeholder-gray-500 text-gray-900 focus:outline-none focus:ring-blue-500 focus:border-blue-500 sm:text-sm" %>
      </div>

      <div>
        <%= f.submit "Enviar instrucciones", class: "group relative w-full flex justify-center py-2 px-4 border border-transparent text-sm font-medium rounded-md text-white bg-blue-600 hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 cursor-pointer" %>
      </div>
    <% end %>

    <div class="text-sm text-center">
      <%= link_to "← Volver al login", new_session_path(resource_name), class: "font-medium text-blue-600 hover:text-blue-500" %>
    </div>
  </div>
</div>
```

#### 8.4 Mensajes de Error

Reemplaza `app/views/devise/shared/_error_messages.html.erb`:

```erb
<% if resource.errors.any? %>
  <div class="bg-red-100 border-l-4 border-red-500 text-red-700 p-4 rounded mb-6">
    <h3 class="font-bold mb-2">
      <%= I18n.t("errors.messages.not_saved",
                 count: resource.errors.count,
                 resource: resource.class.model_name.human.downcase)
       %>
    </h3>
    <ul class="list-disc list-inside">
      <% resource.errors.full_messages.each do |message| %>
        <li><%= message %></li>
      <% end %>
    </ul>
  </div>
<% end %>
```

### Paso 9: Actualizar el Navbar

Edita `app/views/layouts/application.html.erb`:

```erb
<nav class="bg-white shadow-lg">
  <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
    <div class="flex justify-between h-16">
      <div class="flex items-center">
        <%= link_to "Biblioteca", root_path, class: "text-2xl font-bold text-blue-600" %>
      </div>
      <div class="flex items-center space-x-4">
        <%= link_to "Libros", books_path, class: "text-gray-700 hover:text-blue-600 px-3 py-2 rounded-md" %>
        <%= link_to "Autores", authors_path, class: "text-gray-700 hover:text-blue-600 px-3 py-2 rounded-md" %>
        
        <% if user_signed_in? %>
          <span class="text-gray-700">Hola, <%= current_user.email %></span>
          <%= button_to "Cerrar Sesión", destroy_user_session_path, method: :delete, class: "bg-red-500 hover:bg-red-600 text-white px-4 py-2 rounded-md" %>
        <% else %>
          <%= link_to "Iniciar Sesión", new_user_session_path, class: "text-gray-700 hover:text-blue-600 px-3 py-2 rounded-md" %>
          <%= link_to "Registrarse", new_user_registration_path, class: "bg-blue-600 hover:bg-blue-700 text-white px-4 py-2 rounded-md" %>
        <% end %>
      </div>
    </div>
  </div>
</nav>
```

**Helpers de Devise:**
- `user_signed_in?` - ¿Hay un usuario logueado?
- `current_user` - El usuario actual
- `destroy_user_session_path` - Ruta para logout

### Paso 10: Proteger Rutas

Ahora vamos a proteger los controladores para que solo usuarios autenticados puedan crear/editar/eliminar.

#### Proteger BooksController

Edita `app/controllers/books_controller.rb`:

```ruby
class BooksController < ApplicationController
  # Requiere autenticación para todas las acciones excepto index y show
  before_action :authenticate_user!, except: [:index, :show]
  before_action :set_book, only: [:show, :edit, :update, :destroy]
  
  # ... resto del código ...
end
```

#### Proteger AuthorsController

Edita `app/controllers/authors_controller.rb`:

```ruby
class AuthorsController < ApplicationController
  # Requiere autenticación para todas las acciones excepto index y show
  before_action :authenticate_user!, except: [:index, :show]
  before_action :set_author, only: [:show, :edit, :update, :destroy]
  
  # ... resto del código ...
end
```

**¿Qué hace `authenticate_user!`?**
- Verifica si hay un usuario logueado
- Si no hay usuario, redirige al login
- `except: [:index, :show]` - Permite ver sin login

### Paso 11: Probar la Autenticación

```bash
# Asegúrate de que el servidor está corriendo
bin/dev
```

**Prueba el flujo completo:**

1. **Registro:**
   - Ve a `http://localhost:3000/users/sign_up`
   - Crea una cuenta
   - Recibirás un email de confirmación (se abre en el navegador con Letter Opener)

2. **Confirmación:**
   - Click en el enlace del email
   - Tu cuenta será confirmada

3. **Login:**
   - Ve a `http://localhost:3000/users/sign_in`
   - Inicia sesión

4. **Protección de rutas:**
   - Intenta crear un libro sin estar logueado
   - Deberías ser redirigido al login

5. **Logout:**
   - Click en "Cerrar Sesión"

## Configuraciones de Seguridad

### Cambiar Longitud Mínima de Contraseña

Edita `config/initializers/devise.rb`:

```ruby
# Línea ~259
config.password_length = 8..128  # Cambia a 6..128 si quieres mínimo 6
```

### Tiempo de Sesión

```ruby
# Línea ~174
config.timeout_in = 30.minutes  # Sesión expira en 30 minutos
```

### Número Máximo de Intentos de Login

```ruby
# Línea ~191 (descomenta si quieres habilitar lockable)
config.lock_strategy = :failed_attempts
config.maximum_attempts = 5
config.unlock_strategy = :time
config.unlock_in = 1.hour
```

## Personalizar Emails de Devise

### Generar los Mailers

```bash
rails generate devise:controllers users -c=mailers
```

### Personalizar Templates de Email

Los templates están en `app/views/devise/mailer/`:
- `confirmation_instructions.html.erb` - Email de confirmación
- `reset_password_instructions.html.erb` - Recuperar contraseña
- `unlock_instructions.html.erb` - Desbloquear cuenta

## Añadir Campos Personalizados a User

### Añadir Campo "name"

```bash
# Generar migración
rails generate migration AddNameToUsers name:string

# Ejecutar migración
rails db:migrate
```

### Permitir el Parámetro en Devise

Crea `app/controllers/application_controller.rb`:

```ruby
class ApplicationController < ActionController::Base
  before_action :configure_permitted_parameters, if: :devise_controller?

  protected

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:name])
    devise_parameter_sanitizer.permit(:account_update, keys: [:name])
  end
end
```

### Añadir el Campo al Formulario

Edita `app/views/devise/registrations/new.html.erb` y añade:

```erb
<div>
  <%= f.label :name, "Nombre", class: "block text-sm font-medium text-gray-700 mb-2" %>
  <%= f.text_field :name, class: "appearance-none rounded-md relative block w-full px-3 py-2 border border-gray-300 placeholder-gray-500 text-gray-900 focus:outline-none focus:ring-blue-500 focus:border-blue-500 focus:z-10 sm:text-sm" %>
</div>
```

## Checklist de Verificación

- [ ] Devise instalado y configurado
- [ ] Modelo User creado con confirmable
- [ ] Action Mailer configurado
- [ ] Vistas de Devise personalizadas con Tailwind
- [ ] Navbar muestra estado de autenticación
- [ ] Puedes registrarte y recibir email de confirmación
- [ ] Puedes confirmar tu cuenta
- [ ] Puedes iniciar sesión
- [ ] Puedes cerrar sesión
- [ ] Rutas protegidas funcionan correctamente
- [ ] Recuperación de contraseña funciona

## Errores Comunes

### Email no se envía
```ruby
# Verifica config/environments/development.rb
config.action_mailer.delivery_method = :letter_opener
config.action_mailer.perform_deliveries = true
```

### "You have to confirm your email address before continuing"
- Revisa tu email (Letter Opener abre en navegador)
- Click en el enlace de confirmación

### Redirect loop después de login
```ruby
# Asegúrate de tener root_path definido
# config/routes.rb
root "pages#home"
```

### Campos personalizados no se guardan
```ruby
# Verifica application_controller.rb
devise_parameter_sanitizer.permit(:sign_up, keys: [:name])
```

## Próximos Pasos

¡Excelente! Ahora tienes un sistema de autenticación completo.

**Siguiente:** [05 - Relaciones entre Modelos](05-model-relationships.md) - Conectaremos Users, Books y Authors.

## Conceptos Aprendidos

- Instalación y configuración de Devise
- Módulos de Devise
- Personalización de vistas
- Protección de rutas con `authenticate_user!`
- Helpers de Devise (`user_signed_in?`, `current_user`)
- Configuración de Action Mailer
- Campos personalizados en User
- Strong parameters para Devise

---

**Comandos Resumen:**
```bash
# Instalar Devise
bundle add devise
rails generate devise:install
rails generate devise User
rails db:migrate

# Generar vistas
rails generate devise:views

# Añadir campo personalizado
rails generate migration AddNameToUsers name:string
rails db:migrate
```
