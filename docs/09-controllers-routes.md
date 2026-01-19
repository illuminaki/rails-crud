# 09 - Controladores y Rutas en Profundidad

## ¿Qué vamos a aprender?

Este capítulo cubre en detalle:
- Anatomía de un controlador Rails
- Ciclo de vida de una petición
- Tipos de rutas y su configuración
- Callbacks (before/after actions)
- Parámetros y Strong Parameters
- Respuestas y formatos
- Mejores prácticas

## El Ciclo de Vida de una Petición

```
Cliente (Navegador)
    ↓ HTTP Request (GET /books/1)
Router (routes.rb)
    ↓ Determina: BooksController#show
Middleware Stack
    ↓ Autenticación, sesión, cookies, etc.
Controller (before_action)
    ↓ authenticate_user!, set_book
Controller Action (show)
    ↓ @book = Book.find(params[:id])
View Rendering
    ↓ books/show.html.erb
Controller (after_action)
    ↓ Logging, cleanup
Middleware Stack (respuesta)
    ↓ Compresión, headers
Cliente
    ← HTTP Response (HTML)
```

## Anatomía de un Controlador

### Estructura Básica

```ruby
class BooksController < ApplicationController
  # ┌─────────────────────────────────────────┐
  # │ 1. CALLBACKS (before/after/around)      │
  # └─────────────────────────────────────────┘
  before_action :authenticate_user!, except: [:index, :show]
  before_action :set_book, only: [:show, :edit, :update, :destroy]
  before_action :authorize_owner!, only: [:edit, :update, :destroy]
  
  # ┌─────────────────────────────────────────┐
  # │ 2. ACCIONES PÚBLICAS (RESTful)          │
  # └─────────────────────────────────────────┘
  
  # GET /books
  def index
    @books = Book.includes(:author).ordered_by_title
  end
  
  # GET /books/:id
  def show
  end
  
  # GET /books/new
  def new
    @book = current_user.books.build
  end
  
  # POST /books
  def create
    @book = current_user.books.build(book_params)
    
    if @book.save
      redirect_to @book, notice: 'Libro creado exitosamente.'
    else
      render :new, status: :unprocessable_entity
    end
  end
  
  # GET /books/:id/edit
  def edit
  end
  
  # PATCH/PUT /books/:id
  def update
    if @book.update(book_params)
      redirect_to @book, notice: 'Libro actualizado.'
    else
      render :edit, status: :unprocessable_entity
    end
  end
  
  # DELETE /books/:id
  def destroy
    @book.destroy
    redirect_to books_path, notice: 'Libro eliminado.', status: :see_other
  end
  
  # ┌─────────────────────────────────────────┐
  # │ 3. MÉTODOS PRIVADOS                     │
  # └─────────────────────────────────────────┘
  private
  
  def set_book
    @book = Book.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    redirect_to books_path, alert: 'Libro no encontrado.'
  end
  
  def authorize_owner!
    unless @book.user == current_user
      redirect_to books_path, alert: 'No tienes permiso.'
    end
  end
  
  def book_params
    params.require(:book).permit(:title, :author_id, :isbn, :pages, :description)
  end
end
```

## Las 7 Acciones RESTful

Rails sigue el patrón REST (Representational State Transfer):

| Acción | Verbo HTTP | Ruta | Propósito |
|--------|------------|------|-----------|
| `index` | GET | /books | Listar todos los recursos |
| `show` | GET | /books/:id | Mostrar un recurso |
| `new` | GET | /books/new | Formulario para crear |
| `create` | POST | /books | Crear el recurso |
| `edit` | GET | /books/:id/edit | Formulario para editar |
| `update` | PATCH/PUT | /books/:id | Actualizar el recurso |
| `destroy` | DELETE | /books/:id | Eliminar el recurso |

### ¿Por qué REST?

- **Convención sobre configuración** - Rails sabe qué esperar
- **URLs predecibles** - Fácil de entender y documentar
- **Separación de responsabilidades** - Cada acción tiene un propósito
- **Compatibilidad con APIs** - Funciona igual para web y JSON

## Callbacks: before_action, after_action, around_action

### before_action

Se ejecuta **antes** de la acción:

```ruby
class BooksController < ApplicationController
  # Ejecutar antes de TODAS las acciones
  before_action :log_request
  
  # Solo para estas acciones
  before_action :set_book, only: [:show, :edit, :update, :destroy]
  
  # Excepto estas acciones
  before_action :authenticate_user!, except: [:index, :show]
  
  # Condicional
  before_action :check_premium, if: :premium_content?
  
  private
  
  def log_request
    Rails.logger.info "Acción: #{action_name}, User: #{current_user&.id}"
  end
  
  def set_book
    @book = Book.find(params[:id])
  end
  
  def premium_content?
    params[:premium] == 'true'
  end
end
```

### after_action

Se ejecuta **después** de la acción:

```ruby
class BooksController < ApplicationController
  after_action :track_view, only: [:show]
  after_action :log_response
  
  private
  
  def track_view
    @book.increment!(:views_count)
  end
  
  def log_response
    Rails.logger.info "Response status: #{response.status}"
  end
end
```

### around_action

Envuelve la acción (antes y después):

```ruby
class BooksController < ApplicationController
  around_action :measure_time
  
  private
  
  def measure_time
    start_time = Time.current
    yield  # Ejecuta la acción
    duration = Time.current - start_time
    Rails.logger.info "Acción #{action_name} tomó #{duration.round(3)}s"
  end
end
```

### Orden de Ejecución

```
1. before_action :first
2. before_action :second
3. --- ACCIÓN ---
4. after_action :first
5. after_action :second
```

### Detener la Cadena

```ruby
class BooksController < ApplicationController
  before_action :check_maintenance
  
  private
  
  def check_maintenance
    if ENV['MAINTENANCE_MODE'] == 'true'
      render plain: 'Sitio en mantenimiento', status: :service_unavailable
      # Esto detiene la cadena, la acción NO se ejecuta
    end
  end
end
```

## Parámetros (params)

### Tipos de Parámetros

```ruby
# 1. Parámetros de URL (route parameters)
# GET /books/123
params[:id]  # => "123"

# 2. Query parameters
# GET /books?page=2&filter=recent
params[:page]    # => "2"
params[:filter]  # => "recent"

# 3. Form data (POST/PATCH)
# POST /books con body: book[title]=Rails&book[pages]=500
params[:book][:title]  # => "Rails"
params[:book][:pages]  # => "500"
```

### Strong Parameters

**¿Por qué?** Para prevenir mass assignment attacks:

```ruby
# MALO - Vulnerable
@book = Book.create(params[:book])  # Usuario podría enviar user_id, admin, etc.

# BUENO - Seguro
@book = Book.create(book_params)

private

def book_params
  params.require(:book).permit(:title, :author_id, :isbn, :pages, :description)
end
```

### Opciones de permit

```ruby
# Básico
params.require(:book).permit(:title, :pages)

# Con arrays
params.require(:book).permit(:title, category_ids: [])

# Con hashes anidados
params.require(:book).permit(:title, author_attributes: [:id, :name, :_destroy])

# Hash con claves dinámicas
params.require(:settings).permit(preferences: {})

# Permitir todo (¡PELIGROSO! Solo si realmente necesitas)
params.require(:book).permit!
```

### Parámetros Opcionales

```ruby
def book_params
  permitted = [:title, :author_id, :isbn, :pages, :description]
  
  # Añadir parámetros extra solo para admins
  permitted << :featured if current_user.admin?
  
  params.require(:book).permit(permitted)
end
```

### Parámetros con Valores por Defecto

```ruby
def index
  @page = params.fetch(:page, 1).to_i
  @per_page = params.fetch(:per_page, 25).to_i
  @order = params.fetch(:order, 'created_at')
  
  # O usando Ruby 3+ pattern matching
  page = params[:page] || 1
end
```

## Respuestas del Controlador

### render - Renderizar Vistas

```ruby
class BooksController < ApplicationController
  def show
    @book = Book.find(params[:id])
    
    # Por defecto renderiza: app/views/books/show.html.erb
  end
  
  def create
    @book = Book.new(book_params)
    
    if @book.save
      redirect_to @book
    else
      # Renderizar la vista 'new' sin cambiar URL
      render :new, status: :unprocessable_entity
    end
  end
  
  def special
    # Renderizar vista de otro controlador
    render 'other_controller/action'
    
    # Renderizar texto plano
    render plain: 'Hola mundo'
    
    # Renderizar JSON
    render json: { message: 'Hola' }
    
    # Renderizar HTML inline
    render html: '<h1>Hola</h1>'.html_safe
    
    # Renderizar nada
    render nothing: true, status: :ok
    # O en Rails 5+
    head :ok
  end
end
```

### redirect_to - Redireccionar

```ruby
class BooksController < ApplicationController
  def create
    @book = Book.create(book_params)
    
    # Redireccionar a un objeto (usa book_path(@book))
    redirect_to @book
    
    # Con mensaje flash
    redirect_to @book, notice: 'Libro creado!'
    redirect_to books_path, alert: 'Error al crear.'
    
    # A una ruta específica
    redirect_to books_path
    redirect_to root_path
    
    # A URL externa
    redirect_to 'https://google.com', allow_other_host: true
    
    # Volver a la página anterior
    redirect_back(fallback_location: root_path)
    
    # Con status code
    redirect_to @book, status: :see_other  # 303
  end
end
```

### respond_to - Múltiples Formatos

```ruby
class BooksController < ApplicationController
  def index
    @books = Book.all
    
    respond_to do |format|
      format.html  # Renderiza index.html.erb
      format.json { render json: @books }
      format.xml { render xml: @books }
      format.csv { send_data generate_csv(@books), filename: 'books.csv' }
    end
  end
  
  def show
    @book = Book.find(params[:id])
    
    respond_to do |format|
      format.html
      format.json { render json: @book }
      format.pdf do
        pdf = BookPdf.new(@book)
        send_data pdf.render, filename: "#{@book.title}.pdf", type: 'application/pdf'
      end
    end
  end
  
  private
  
  def generate_csv(books)
    CSV.generate(headers: true) do |csv|
      csv << ['ID', 'Título', 'Autor', 'Páginas']
      books.each do |book|
        csv << [book.id, book.title, book.author&.name, book.pages]
      end
    end
  end
end
```

### Enviar Archivos

```ruby
class DocumentsController < ApplicationController
  def download
    @document = Document.find(params[:id])
    
    # Enviar archivo para descarga
    send_file @document.file.path,
              filename: @document.original_filename,
              type: @document.content_type,
              disposition: 'attachment'
    
    # O inline (mostrar en navegador)
    send_file @document.file.path, disposition: 'inline'
  end
  
  def stream
    # Enviar datos generados dinámicamente
    send_data generate_pdf,
              filename: 'report.pdf',
              type: 'application/pdf',
              disposition: 'attachment'
  end
end
```

## Rutas en Profundidad

### Archivo routes.rb

```ruby
# config/routes.rb
Rails.application.routes.draw do
  # Página de inicio
  root 'pages#home'
  
  # Recursos RESTful completos
  resources :books
  
  # Recursos con acciones limitadas
  resources :authors, only: [:index, :show]
  
  # Recursos excepto algunas acciones
  resources :categories, except: [:destroy]
  
  # Recursos anidados
  resources :authors do
    resources :books, only: [:index, :new, :create]
  end
  # Genera: /authors/:author_id/books
  
  # Rutas personalizadas dentro de resources
  resources :books do
    member do
      post :publish     # POST /books/:id/publish
      get :preview      # GET /books/:id/preview
    end
    
    collection do
      get :search       # GET /books/search
      post :import      # POST /books/import
    end
  end
end
```

### Tipos de Rutas

```ruby
# GET simple
get '/about', to: 'pages#about'

# Con nombre personalizado
get '/about', to: 'pages#about', as: :about_page
# Genera helper: about_page_path

# POST
post '/contact', to: 'messages#create'

# PATCH/PUT
patch '/settings', to: 'settings#update'
put '/settings', to: 'settings#update'

# DELETE
delete '/account', to: 'users#destroy'

# Múltiples verbos
match '/api', to: 'api#endpoint', via: [:get, :post]

# Cualquier verbo (¡cuidado!)
match '/legacy', to: 'legacy#handle', via: :all
```

### Rutas con Parámetros

```ruby
# Parámetro obligatorio
get '/books/:id', to: 'books#show'
# URL: /books/123 → params[:id] = "123"

# Parámetro opcional
get '/books(/:id)', to: 'books#show'
# URL: /books o /books/123

# Múltiples parámetros
get '/authors/:author_id/books/:id', to: 'books#show'

# Parámetros con restricciones
get '/books/:id', to: 'books#show', constraints: { id: /\d+/ }
# Solo acepta números

# Parámetros con formato
get '/api/v:version/books', to: 'api/books#index'
# URL: /api/v1/books → params[:version] = "1"
```

### Namespaces y Scopes

```ruby
# Namespace: cambia URL y controlador
namespace :admin do
  resources :books
end
# URL: /admin/books
# Controller: Admin::BooksController
# Helper: admin_books_path

# Scope: solo cambia URL
scope '/admin' do
  resources :books
end
# URL: /admin/books
# Controller: BooksController
# Helper: books_path

# Module: solo cambia controlador
scope module: 'admin' do
  resources :books
end
# URL: /books
# Controller: Admin::BooksController

# Scope con path personalizado
scope path: '/api/v1', module: 'api/v1', as: 'api_v1' do
  resources :books
end
# URL: /api/v1/books
# Controller: Api::V1::BooksController
# Helper: api_v1_books_path
```

### Recursos Anidados

```ruby
# Anidamiento simple
resources :authors do
  resources :books
end
# Rutas generadas:
# GET    /authors/:author_id/books          books#index
# GET    /authors/:author_id/books/new      books#new
# POST   /authors/:author_id/books          books#create
# GET    /authors/:author_id/books/:id      books#show
# etc...

# Shallow nesting (recomendado)
resources :authors do
  resources :books, shallow: true
end
# Index, new, create usan /authors/:author_id/books
# Show, edit, update, destroy usan /books/:id
# Más limpio para acciones que no necesitan el parent

# Anidamiento limitado
resources :authors do
  resources :books, only: [:index, :new, :create]
end
resources :books, only: [:show, :edit, :update, :destroy]
```

### Rutas para API

```ruby
namespace :api do
  namespace :v1 do
    resources :books, only: [:index, :show, :create, :update, :destroy]
    resources :authors, only: [:index, :show]
    
    # Autenticación
    post '/login', to: 'sessions#create'
    delete '/logout', to: 'sessions#destroy'
  end
end

# Con defaults (devolver JSON por defecto)
namespace :api, defaults: { format: :json } do
  namespace :v1 do
    resources :books
  end
end
```

### Constraints Avanzados

```ruby
# Constraint con regex
get '/books/:id', to: 'books#show', constraints: { id: /\d+/ }

# Constraint con clase
class AdminConstraint
  def self.matches?(request)
    user = User.find_by(id: request.session[:user_id])
    user&.admin?
  end
end

constraints AdminConstraint do
  namespace :admin do
    resources :users
  end
end

# Constraint por subdominio
constraints subdomain: 'api' do
  resources :books
end
# Solo responde en api.miapp.com/books

# Constraint por IP
constraints ip: /192\.168\..*/ do
  resources :internal_reports
end
```

### Helpers de Rutas

```ruby
# Ver todas las rutas
# Terminal: rails routes

# Filtrar rutas
# rails routes -g books
# rails routes -c books

# En código, usar helpers:
books_path           # => "/books"
book_path(@book)     # => "/books/1"
new_book_path        # => "/books/new"
edit_book_path(@book) # => "/books/1/edit"

# Con parámetros
books_path(page: 2, sort: 'title')  # => "/books?page=2&sort=title"

# URLs completas
books_url            # => "http://localhost:3000/books"
books_url(host: 'miapp.com')  # => "http://miapp.com/books"
```

## Helpers del Controlador

### Flash Messages

```ruby
class BooksController < ApplicationController
  def create
    @book = Book.new(book_params)
    
    if @book.save
      # Para la siguiente petición
      flash[:notice] = 'Libro creado!'
      redirect_to @book
      
      # Shorthand
      redirect_to @book, notice: 'Libro creado!'
      redirect_to books_path, alert: 'Error al crear.'
    else
      # Para la petición actual (útil con render)
      flash.now[:alert] = 'Por favor corrige los errores.'
      render :new
    end
  end
end
```

### Sesiones

```ruby
class SessionsController < ApplicationController
  def create
    user = User.authenticate(params[:email], params[:password])
    
    if user
      session[:user_id] = user.id
      session[:logged_in_at] = Time.current
      redirect_to root_path
    else
      render :new
    end
  end
  
  def destroy
    session.delete(:user_id)
    # O limpiar todo:
    reset_session
    redirect_to root_path
  end
end
```

### Cookies

```ruby
class PreferencesController < ApplicationController
  def update
    # Cookie simple (expira al cerrar navegador)
    cookies[:theme] = params[:theme]
    
    # Cookie con expiración
    cookies[:remember_token] = {
      value: generate_token,
      expires: 1.year.from_now,
      httponly: true,
      secure: Rails.env.production?
    }
    
    # Cookie permanente (20 años)
    cookies.permanent[:locale] = params[:locale]
    
    # Cookie firmada (verificable)
    cookies.signed[:user_id] = current_user.id
    
    # Cookie encriptada (segura)
    cookies.encrypted[:secret_data] = sensitive_info
  end
  
  def show
    @theme = cookies[:theme]
    @user_id = cookies.signed[:user_id]
  end
end
```

## Streaming y Descargas

```ruby
class ReportsController < ApplicationController
  include ActionController::Live
  
  # Streaming para archivos grandes
  def stream_report
    response.headers['Content-Type'] = 'text/csv'
    response.headers['Content-Disposition'] = 'attachment; filename="report.csv"'
    
    response.stream.write "ID,Nombre,Email\n"
    
    User.find_each do |user|
      response.stream.write "#{user.id},#{user.name},#{user.email}\n"
    end
  ensure
    response.stream.close
  end
end
```

## Manejo de Errores

```ruby
class ApplicationController < ActionController::Base
  rescue_from ActiveRecord::RecordNotFound, with: :not_found
  rescue_from ActionController::ParameterMissing, with: :bad_request
  rescue_from Pundit::NotAuthorizedError, with: :forbidden
  
  private
  
  def not_found
    respond_to do |format|
      format.html { render 'errors/not_found', status: :not_found }
      format.json { render json: { error: 'No encontrado' }, status: :not_found }
    end
  end
  
  def bad_request(exception)
    render json: { error: exception.message }, status: :bad_request
  end
  
  def forbidden
    redirect_to root_path, alert: 'No tienes permiso para realizar esta acción.'
  end
end
```

## Mejores Prácticas

### 1. Controladores Delgados

```ruby
# MAL - Controlador gordo
class OrdersController < ApplicationController
  def create
    @order = Order.new(order_params)
    @order.user = current_user
    @order.total = calculate_total(@order)
    @order.apply_discount(params[:coupon])
    @order.validate_stock
    @order.reserve_items
    @order.send_notification
    # ... 50 líneas más
  end
end

# BIEN - Usa servicios
class OrdersController < ApplicationController
  def create
    result = OrderCreationService.call(
      user: current_user,
      params: order_params,
      coupon: params[:coupon]
    )
    
    if result.success?
      redirect_to result.order, notice: 'Orden creada!'
    else
      @order = result.order
      flash.now[:alert] = result.errors.join(', ')
      render :new
    end
  end
end
```

### 2. Una Responsabilidad por Acción

```ruby
# MAL - Acción hace demasiado
def show
  @book = Book.find(params[:id])
  @reviews = @book.reviews.recent
  @related_books = Book.related_to(@book)
  @author_books = @book.author.books
  @purchase_options = fetch_purchase_options
  # ...
end

# BIEN - Usa helpers o decorators
def show
  @book = Book.find(params[:id])
  @presenter = BookPresenter.new(@book)
end
```

### 3. Usa Concerns para Código Compartido

```ruby
# app/controllers/concerns/authenticatable.rb
module Authenticatable
  extend ActiveSupport::Concern
  
  included do
    before_action :authenticate_user!
    helper_method :current_user, :user_signed_in?
  end
  
  private
  
  def current_user
    @current_user ||= User.find_by(id: session[:user_id])
  end
  
  def user_signed_in?
    current_user.present?
  end
  
  def authenticate_user!
    redirect_to login_path unless user_signed_in?
  end
end

# Uso
class ApplicationController < ActionController::Base
  include Authenticatable
end
```

## Checklist de Buenas Prácticas

- [ ] Usa las 7 acciones RESTful cuando sea posible
- [ ] Mantén los controladores delgados (< 100 líneas)
- [ ] Usa Strong Parameters para todos los formularios
- [ ] Implementa autorización (quién puede hacer qué)
- [ ] Maneja errores gracefully con rescue_from
- [ ] Usa before_action para DRY
- [ ] Responde a múltiples formatos cuando sea necesario
- [ ] Documenta acciones no estándar
- [ ] Usa namespaces para organizar (admin/, api/)
- [ ] Evita lógica de negocio en controladores

## Próximos Pasos

Continúa aprendiendo sobre:

**Siguiente:** [10 - Temas Esenciales de Rails](10-rails-essentials.md)

---

**Comandos Útiles:**
```bash
# Ver todas las rutas
rails routes

# Filtrar rutas
rails routes -g books
rails routes -c BooksController

# Generar controlador
rails generate controller Books index show new create edit update destroy

# Generar controlador API
rails generate controller Api::V1::Books --no-helper --no-assets
```
