# Background Jobs en Rails - Guia Teorica Completa

Este documento explica en detalle el sistema de trabajos en segundo plano en Rails: **Active Job**, adaptadores con y sin **Redis**, **Sidekiq**, **Solid Queue**, y las mejores practicas para procesar tareas asincronas.

---

## Tabla de Contenidos

1. [Introduccion a Background Jobs](#introduccion-a-background-jobs)
2. [Por que usar Jobs en Segundo Plano](#por-que-usar-jobs-en-segundo-plano)
3. [Active Job - El Framework](#active-job---el-framework)
4. [Adaptadores sin Redis](#adaptadores-sin-redis)
5. [Adaptadores con Redis](#adaptadores-con-redis)
6. [Sidekiq - El Mas Popular](#sidekiq---el-mas-popular)
7. [Solid Queue - Sin Redis (Rails 8+)](#solid-queue---sin-redis-rails-8)
8. [Configuracion de Colas](#configuracion-de-colas)
9. [Manejo de Errores y Reintentos](#manejo-de-errores-y-reintentos)
10. [Jobs Programados y Recurrentes](#jobs-programados-y-recurrentes)
11. [Testing de Jobs](#testing-de-jobs)
12. [Buenas Practicas](#buenas-practicas)
13. [Ejercicios Practicos](#ejercicios-practicos)

---

## Introduccion a Background Jobs

Los **Background Jobs** (trabajos en segundo plano) son tareas que se ejecutan fuera del ciclo de solicitud/respuesta HTTP. Permiten que las acciones del usuario respondan rapidamente mientras el trabajo pesado se procesa de forma asincrona.

### Flujo Sin Jobs (Sincrono)

```
Usuario -> Request -> Enviar Email (3 seg) -> Procesar Imagen (5 seg) -> Response
                                    Total: 8+ segundos de espera
```

### Flujo Con Jobs (Asincrono)

```
Usuario -> Request -> Encolar Jobs -> Response (inmediato)
                           |
                           v
                   [Cola de Trabajos]
                           |
                           v
                   Worker procesa en segundo plano
```

### Casos de Uso Comunes

| Tarea | Sin Jobs | Con Jobs |
|-------|----------|----------|
| Enviar emails | Bloquea la respuesta | Usuario no espera |
| Procesar imagenes | Timeout posible | Se procesa cuando hay recursos |
| Importar CSV | Pagina colgada | Notificacion cuando termina |
| Generar reportes | Memory timeout | Archivo disponible despues |
| Sincronizar APIs | Errores de red | Reintentos automaticos |
| Notificaciones push | Multiples llamadas bloqueantes | Procesamiento paralelo |

---

## Por que usar Jobs en Segundo Plano

### Problema: Tareas Lentas en Controladores

```ruby
# MAL: Todo sincrono en el controlador
class UsersController < ApplicationController
  def create
    @user = User.new(user_params)
    
    if @user.save
      # Estas operaciones bloquean la respuesta:
      UserMailer.welcome(@user).deliver_now          # 2-3 segundos
      @user.avatar.attach(params[:avatar])            # 1-2 segundos
      ImageProcessor.resize(@user.avatar)             # 3-5 segundos
      SlackNotifier.new_user(@user)                   # 1 segundo
      AnalyticsService.track('user_created', @user)   # 0.5 segundos
      
      redirect_to @user  # Usuario espero 8+ segundos!
    else
      render :new
    end
  end
end
```

### Solucion: Jobs en Segundo Plano

```ruby
# BIEN: Jobs asincronos
class UsersController < ApplicationController
  def create
    @user = User.new(user_params)
    
    if @user.save
      # Encolar trabajos (inmediato, < 50ms)
      WelcomeEmailJob.perform_later(@user)
      ProcessAvatarJob.perform_later(@user, params[:avatar])
      NotifySlackJob.perform_later(@user)
      TrackAnalyticsJob.perform_later('user_created', @user.id)
      
      redirect_to @user  # Respuesta inmediata!
    else
      render :new
    end
  end
end
```

### Beneficios

1. **Respuestas Rapidas**: El usuario no espera tareas lentas
2. **Escalabilidad**: Los workers pueden escalar independientemente
3. **Resiliencia**: Reintentos automaticos ante fallos
4. **Desacoplamiento**: Logica separada y mantenible
5. **Prioridades**: Tareas criticas primero, las demas despues

---

## Active Job - El Framework

**Active Job** es el framework de Rails para declarar y ejecutar trabajos. Proporciona una interfaz unificada sobre diferentes backends (adaptadores).

### Crear un Job

```bash
# Generador de Rails
rails generate job SendWelcomeEmail
# Crea: app/jobs/send_welcome_email_job.rb
```

```ruby
# app/jobs/send_welcome_email_job.rb
class SendWelcomeEmailJob < ApplicationJob
  queue_as :default
  
  def perform(user)
    UserMailer.welcome(user).deliver_now
  end
end
```

### Anatomia de un Job

```ruby
class ProcessBookJob < ApplicationJob
  # Cola donde se ejecutara
  queue_as :low_priority
  
  # Descartar si el registro ya no existe
  discard_on ActiveRecord::RecordNotFound
  
  # Reintentar en caso de error de red
  retry_on Net::OpenTimeout, wait: 5.seconds, attempts: 3
  
  # Callbacks
  before_perform :log_start
  after_perform :log_completion
  around_perform :measure_time
  
  # El metodo principal - recibe los argumentos
  def perform(book_id, options = {})
    book = Book.find(book_id)
    
    # Logica del trabajo
    book.process_cover_image
    book.generate_preview
    book.update!(processed: true)
  end
  
  private
  
  def log_start
    Rails.logger.info "Iniciando ProcessBookJob..."
  end
  
  def log_completion
    Rails.logger.info "ProcessBookJob completado"
  end
  
  def measure_time
    start = Time.current
    yield
    duration = Time.current - start
    Rails.logger.info "Duracion: #{duration.round(2)} segundos"
  end
end
```

### Ejecutar Jobs

```ruby
# Ejecutar inmediatamente (sincrono - para testing)
SendWelcomeEmailJob.perform_now(user)

# Encolar para ejecucion asincrona
SendWelcomeEmailJob.perform_later(user)

# Programar para el futuro
SendWelcomeEmailJob.set(wait: 1.hour).perform_later(user)
SendWelcomeEmailJob.set(wait_until: Date.tomorrow.noon).perform_later(user)

# Especificar cola
SendWelcomeEmailJob.set(queue: :urgent).perform_later(user)

# Multiples opciones
SendWelcomeEmailJob.set(
  wait: 5.minutes,
  queue: :mailers,
  priority: 10
).perform_later(user)
```

### Argumentos de Jobs

```ruby
# Los argumentos deben ser serializables
class ExampleJob < ApplicationJob
  def perform(
    user,           # ActiveRecord se serializa con GlobalID
    name,           # Strings
    count,          # Numeros
    enabled,        # Booleanos
    options,        # Hashes (con claves Symbol o String)
    items,          # Arrays
    date,           # Date, Time, DateTime
    range           # Rangos
  )
    # ...
  end
end

# Llamada
ExampleJob.perform_later(
  @user,
  "Ejemplo",
  42,
  true,
  { format: :pdf, size: :large },
  [1, 2, 3],
  Date.today,
  1..10
)
```

### GlobalID - Serializacion de Modelos

Active Job usa GlobalID para serializar modelos ActiveRecord:

```ruby
# En lugar de pasar el objeto, se pasa una referencia
user = User.find(1)

# Internamente Rails convierte:
SendEmailJob.perform_later(user)
# A algo como:
# { "_aj_globalid" => "gid://myapp/User/1" }

# El job recibe el objeto completo (se carga de la BD)
class SendEmailJob < ApplicationJob
  def perform(user)
    # user es el objeto User completo, no solo el ID
    user.email  # Funciona!
  end
end
```

---

## Adaptadores sin Redis

Rails soporta varios adaptadores que NO requieren Redis.

### 1. Async (Por Defecto en Desarrollo)

Ejecuta jobs en un pool de threads en el mismo proceso.

```ruby
# config/application.rb
config.active_job.queue_adapter = :async

# O en config/environments/development.rb
Rails.application.configure do
  config.active_job.queue_adapter = :async
end
```

**Caracteristicas:**
- No requiere dependencias externas
- Jobs se pierden si el proceso se reinicia
- Perfecto para desarrollo
- NO usar en produccion

### 2. Inline (Para Testing)

Ejecuta jobs inmediatamente en el mismo hilo.

```ruby
# config/environments/test.rb
Rails.application.configure do
  config.active_job.queue_adapter = :inline
end
```

**Caracteristicas:**
- Sincrono (no hay "segundo plano")
- Util para tests
- Facil debugging

### 3. Solid Queue (Rails 8+ - Recomendado)

Usa la base de datos como cola. NO requiere Redis.

```ruby
# Gemfile
gem 'solid_queue'

# config/application.rb
config.active_job.queue_adapter = :solid_queue
```

Ver seccion detallada mas adelante.

### 4. Delayed Job (ActiveRecord)

Almacena jobs en la base de datos.

```ruby
# Gemfile
gem 'delayed_job_activerecord'
```

```bash
# Generar migracion
rails generate delayed_job:active_record
rails db:migrate
```

```ruby
# config/application.rb
config.active_job.queue_adapter = :delayed_job
```

```bash
# Ejecutar workers
bin/delayed_job start
# O en primer plano
rake jobs:work
```

**Tabla en la BD:**

```ruby
# La migracion crea esta tabla
create_table :delayed_jobs do |t|
  t.integer :priority, default: 0
  t.integer :attempts, default: 0
  t.text :handler                 # Job serializado
  t.text :last_error
  t.datetime :run_at
  t.datetime :locked_at
  t.datetime :failed_at
  t.string :locked_by
  t.string :queue
  t.timestamps
end
```

**Caracteristicas:**
- Sin dependencias externas (usa PostgreSQL/MySQL/SQLite)
- Persistencia de jobs
- Mas lento que Redis (~100 jobs/seg vs ~10,000/seg)
- Bueno para apps pequenas/medianas

### 5. Good Job (PostgreSQL)

Usa PostgreSQL con LISTEN/NOTIFY para mejor rendimiento.

```ruby
# Gemfile
gem 'good_job'
```

```bash
rails generate good_job:install
rails db:migrate
```

```ruby
# config/application.rb
config.active_job.queue_adapter = :good_job
```

```ruby
# config/initializers/good_job.rb
Rails.application.configure do
  config.good_job.execution_mode = :async  # o :external
  config.good_job.queues = '+default,mailers:2'
  config.good_job.max_threads = 5
  config.good_job.poll_interval = 30
  config.good_job.shutdown_timeout = 25
end
```

**Caracteristicas:**
- Usa caracteristicas avanzadas de PostgreSQL
- Mejor rendimiento que Delayed Job
- Dashboard incluido
- Excelente para produccion sin Redis

### Comparativa de Adaptadores sin Redis

| Adaptador | Persistencia | Rendimiento | Complejidad | Caso de Uso |
|-----------|--------------|-------------|-------------|-------------|
| Async | No | Alta | Minima | Solo desarrollo |
| Inline | No | N/A | Minima | Solo testing |
| Delayed Job | Si | Baja | Baja | Apps pequenas |
| Good Job | Si | Media-Alta | Media | Apps PostgreSQL |
| Solid Queue | Si | Media-Alta | Baja | Rails 8+ |

---

## Adaptadores con Redis

Redis es un almacen de datos en memoria, extremadamente rapido para colas.

### Por que Redis?

```
                    Velocidad de Operacion
PostgreSQL (Delayed Job) -------> ~100 ops/seg
PostgreSQL (Good Job)    -------> ~1,000 ops/seg
Redis (Sidekiq)          -------> ~10,000+ ops/seg
```

**Ventajas de Redis:**
- Extremadamente rapido (memoria)
- Pub/Sub para notificaciones en tiempo real
- Estructuras de datos optimizadas para colas
- Persistencia opcional
- Clustering para alta disponibilidad

### Configurar Redis

```yaml
# config/cable.yml (Action Cable usa Redis tambien)
development:
  adapter: async

production:
  adapter: redis
  url: <%= ENV.fetch("REDIS_URL") { "redis://localhost:6379/1" } %>
```

```ruby
# config/initializers/redis.rb
$redis = Redis.new(url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0"))
```

### Docker Compose con Redis

```yaml
# docker-compose.yml
version: '3.8'

services:
  web:
    build: .
    command: rails server -b 0.0.0.0
    volumes:
      - .:/app
    ports:
      - "3000:3000"
    depends_on:
      - db
      - redis
    environment:
      - REDIS_URL=redis://redis:6379/0

  db:
    image: postgres:15
    volumes:
      - postgres_data:/var/lib/postgresql/data
    environment:
      - POSTGRES_PASSWORD=password

  redis:
    image: redis:7-alpine
    volumes:
      - redis_data:/data
    ports:
      - "6379:6379"

  sidekiq:
    build: .
    command: bundle exec sidekiq
    volumes:
      - .:/app
    depends_on:
      - db
      - redis
    environment:
      - REDIS_URL=redis://redis:6379/0

volumes:
  postgres_data:
  redis_data:
```

---

## Sidekiq - El Mas Popular

**Sidekiq** es el adaptador de jobs mas usado en produccion. Requiere Redis.

### Instalacion

```ruby
# Gemfile
gem 'sidekiq'
```

```ruby
# config/application.rb
config.active_job.queue_adapter = :sidekiq
```

```ruby
# config/initializers/sidekiq.rb
Sidekiq.configure_server do |config|
  config.redis = { url: ENV.fetch('REDIS_URL', 'redis://localhost:6379/0') }
end

Sidekiq.configure_client do |config|
  config.redis = { url: ENV.fetch('REDIS_URL', 'redis://localhost:6379/0') }
end
```

### Configuracion de Colas

```yaml
# config/sidekiq.yml
:concurrency: 5
:queues:
  - [critical, 3]    # Peso 3 (mas prioritaria)
  - [default, 2]     # Peso 2
  - [low, 1]         # Peso 1 (menos prioritaria)

# Configuracion avanzada
:timeout: 25
:poll_interval_average: 5
:average_scheduled_poll_interval: 15
```

### Ejecutar Sidekiq

```bash
# En desarrollo
bundle exec sidekiq

# Con archivo de configuracion
bundle exec sidekiq -C config/sidekiq.yml

# Especificar colas
bundle exec sidekiq -q critical -q default -q low
```

### Dashboard Web

```ruby
# config/routes.rb
require 'sidekiq/web'

Rails.application.routes.draw do
  # Proteger con autenticacion
  authenticate :user, ->(u) { u.admin? } do
    mount Sidekiq::Web => '/sidekiq'
  end
  
  # O con HTTP Basic Auth
  Sidekiq::Web.use Rack::Auth::Basic do |username, password|
    ActiveSupport::SecurityUtils.secure_compare(
      username, ENV['SIDEKIQ_USERNAME']
    ) & ActiveSupport::SecurityUtils.secure_compare(
      password, ENV['SIDEKIQ_PASSWORD']
    )
  end
  mount Sidekiq::Web => '/sidekiq'
end
```

### Jobs Nativos de Sidekiq (Opcional)

Ademas de Active Job, puedes usar la API nativa de Sidekiq:

```ruby
# app/workers/hard_worker.rb
class HardWorker
  include Sidekiq::Worker
  
  sidekiq_options queue: :critical, retry: 5, backtrace: true
  
  def perform(user_id, count)
    user = User.find(user_id)
    user.process_something(count)
  end
end

# Uso
HardWorker.perform_async(user.id, 100)
HardWorker.perform_in(1.hour, user.id, 100)
HardWorker.perform_at(Time.current + 1.day, user.id, 100)
```

**Diferencias Active Job vs Sidekiq Nativo:**

| Aspecto | Active Job | Sidekiq Nativo |
|---------|------------|----------------|
| Portabilidad | Cambiar backend facil | Solo Sidekiq |
| GlobalID | Automatico | Manual |
| Sintaxis | `perform_later` | `perform_async` |
| Rendimiento | ~5% overhead | Maximo |
| Caracteristicas | Unificadas | Todas de Sidekiq |

### Sidekiq Pro y Enterprise

Versiones de pago con caracteristicas adicionales:

**Pro ($985/ano):**
- Batches (agrupar jobs)
- Reliable fetch (no perder jobs)
- Pause queues

**Enterprise ($1,850/ano):**
- Rate limiting
- Unique jobs
- Periodic jobs (cron)
- Multi-tenancy

---

## Solid Queue - Sin Redis (Rails 8+)

**Solid Queue** es el nuevo adaptador oficial de Rails 8. Usa la base de datos como backend.

### Por que Solid Queue?

1. **Sin Redis**: Una dependencia menos en infraestructura
2. **Oficial de Rails**: Mantenido por el core team
3. **Transacciones ACID**: Garantias de la base de datos
4. **Simplicidad**: Configuracion minima

### Instalacion

```ruby
# Gemfile
gem 'solid_queue'
```

```bash
# Instalar
bin/rails solid_queue:install

# Ejecutar migraciones
bin/rails db:migrate
```

### Configuracion

```yaml
# config/solid_queue.yml
default: &default
  dispatchers:
    - polling_interval: 1
      batch_size: 500
  workers:
    - queues: "*"
      threads: 5
      polling_interval: 0.1

development:
  <<: *default

production:
  <<: *default
  workers:
    - queues: [critical, default]
      threads: 10
      polling_interval: 0.1
    - queues: [low]
      threads: 3
      polling_interval: 1
```

```ruby
# config/application.rb
config.active_job.queue_adapter = :solid_queue
```

### Ejecutar Workers

```bash
# En desarrollo (junto con rails server)
bin/rails server

# Workers separados
bin/rails solid_queue:start

# O con foreman
# Procfile
web: bin/rails server
worker: bin/rails solid_queue:start
```

### Tablas de Solid Queue

```ruby
# Las migraciones crean estas tablas:

# solid_queue_jobs - Jobs pendientes
# solid_queue_scheduled_executions - Jobs programados
# solid_queue_ready_executions - Listos para ejecutar
# solid_queue_claimed_executions - En proceso
# solid_queue_failed_executions - Fallidos
# solid_queue_blocked_executions - Bloqueados (concurrency)
# solid_queue_pauses - Colas pausadas
# solid_queue_processes - Workers activos
# solid_queue_semaphores - Control de concurrencia
```

### Caracteristicas de Solid Queue

```ruby
class ImportDataJob < ApplicationJob
  # Limitar concurrencia (ej: solo 2 imports a la vez)
  limits_concurrency to: 2, key: ->(file_id) { file_id }
  
  queue_as :imports
  
  def perform(file_id)
    file = ImportFile.find(file_id)
    file.process!
  end
end
```

### Comparativa: Sidekiq vs Solid Queue

| Aspecto | Sidekiq | Solid Queue |
|---------|---------|-------------|
| Backend | Redis | Base de datos |
| Rendimiento | ~10,000 jobs/seg | ~1,000 jobs/seg |
| Infraestructura | Redis necesario | Solo BD |
| Dashboard | Incluido | Basico (Mission Control) |
| Licencia | MIT (basico) | MIT |
| Caracteristicas Pro | De pago | Gratis |
| Ideal para | Alto volumen | Mayoría de apps |

---

## Configuracion de Colas

### Estrategia de Colas

```ruby
# app/jobs/application_job.rb
class ApplicationJob < ActiveJob::Base
  # Cola por defecto
  queue_as :default
end

# Jobs con diferentes prioridades
class UrgentNotificationJob < ApplicationJob
  queue_as :critical
end

class SendNewsletterJob < ApplicationJob
  queue_as :low
end

class ProcessImageJob < ApplicationJob
  queue_as :media
end

class SendEmailJob < ApplicationJob
  queue_as :mailers
end
```

### Colas Dinamicas

```ruby
class ProcessDataJob < ApplicationJob
  queue_as do
    if self.arguments.first.priority == 'high'
      :critical
    else
      :default
    end
  end
  
  def perform(data)
    # ...
  end
end
```

### Organizacion Recomendada

```yaml
# config/sidekiq.yml
:queues:
  - critical           # Pagos, autenticacion
  - default            # Operaciones normales
  - mailers            # Emails
  - webhooks           # Llamadas a APIs externas
  - low                # Reportes, analytics
  - maintenance        # Limpieza, backups
```

---

## Manejo de Errores y Reintentos

### Reintentos Automaticos

```ruby
class UnreliableApiJob < ApplicationJob
  # Reintentar hasta 5 veces con backoff exponencial
  retry_on Net::OpenTimeout, wait: :polynomially_longer, attempts: 5
  
  # Reintentar errores especificos
  retry_on Faraday::TimeoutError, wait: 10.seconds, attempts: 3
  
  # Reintentar con calculo personalizado
  retry_on CustomError, wait: ->(executions) { executions * 2 }
  
  # Callback cuando se agotan los reintentos
  retry_on ApiRateLimitError, attempts: 10 do |job, error|
    Rails.logger.error "Job #{job.job_id} fallo: #{error.message}"
    AdminNotifier.job_failed(job, error)
  end
  
  def perform(api_call_params)
    ExternalApi.call(api_call_params)
  end
end
```

### Descartar Jobs

```ruby
class ProcessUserJob < ApplicationJob
  # Descartar si el usuario ya no existe
  discard_on ActiveRecord::RecordNotFound
  
  # Descartar multiples errores
  discard_on ActiveRecord::RecordNotFound, ActiveRecord::RecordInvalid
  
  # Con callback
  discard_on CustomError do |job, error|
    Rails.logger.warn "Descartando job: #{error.message}"
  end
  
  def perform(user_id)
    user = User.find(user_id)
    user.process!
  end
end
```

### Manejo Manual de Errores

```ruby
class RobustJob < ApplicationJob
  def perform(data)
    begin
      risky_operation(data)
    rescue RecoverableError => e
      # Loguear y reintentar manualmente
      Rails.logger.warn "Error recuperable: #{e.message}"
      self.class.set(wait: 5.minutes).perform_later(data)
    rescue FatalError => e
      # Notificar y no reintentar
      ErrorNotifier.notify(e, job: self.class.name, data: data)
      raise  # Re-lanzar para que quede en failed
    rescue StandardError => e
      # Error inesperado
      Sentry.capture_exception(e)
      raise
    end
  end
end
```

### Dead Letter Queue (Jobs Fallidos)

```ruby
# Ver jobs fallidos en Sidekiq
Sidekiq::DeadSet.new.each do |job|
  puts "Job: #{job.klass}"
  puts "Args: #{job.args}"
  puts "Error: #{job['error_message']}"
end

# Reintentar todos los jobs fallidos
Sidekiq::DeadSet.new.retry_all

# Limpiar jobs fallidos
Sidekiq::DeadSet.new.clear
```

### Monitoreo y Alertas

```ruby
# config/initializers/sidekiq.rb
Sidekiq.configure_server do |config|
  config.on(:startup) do
    Rails.logger.info "Sidekiq iniciado"
  end
  
  config.on(:shutdown) do
    Rails.logger.info "Sidekiq detenido"
  end
  
  config.death_handlers << ->(job, ex) do
    # Notificar cuando un job falla definitivamente
    Sentry.capture_exception(ex, extra: {
      job_class: job['class'],
      job_args: job['args']
    })
    
    SlackNotifier.job_died(job, ex)
  end
end
```

---

## Jobs Programados y Recurrentes

### Programar para el Futuro

```ruby
# Ejecutar en 1 hora
SendReminderJob.set(wait: 1.hour).perform_later(user)

# Ejecutar manana a las 9am
SendReportJob.set(wait_until: Date.tomorrow + 9.hours).perform_later

# Ejecutar en fecha especifica
PublishPostJob.set(wait_until: post.publish_at).perform_later(post)
```

### Jobs Recurrentes con sidekiq-cron

```ruby
# Gemfile
gem 'sidekiq-cron'
```

```ruby
# config/initializers/sidekiq.rb
schedule = {
  'daily_cleanup' => {
    'cron' => '0 3 * * *',  # 3 AM todos los dias
    'class' => 'CleanupJob',
    'queue' => 'maintenance'
  },
  'hourly_sync' => {
    'cron' => '0 * * * *',  # Cada hora
    'class' => 'SyncDataJob'
  },
  'weekly_report' => {
    'cron' => '0 9 * * 1',  # Lunes 9 AM
    'class' => 'WeeklyReportJob',
    'args' => { format: 'pdf' }
  }
}

Sidekiq::Cron::Job.load_from_hash(schedule) if Sidekiq.server?
```

### Jobs Recurrentes con Solid Queue

```ruby
# config/solid_queue.yml
default: &default
  recurring:
    cleanup:
      class: CleanupJob
      schedule: every hour
    daily_report:
      class: DailyReportJob
      schedule: at 9am every day
      args: [pdf]
    weekly_digest:
      class: WeeklyDigestJob
      schedule: at 10am on Monday
```

### Alternativa: Clockwork

```ruby
# Gemfile
gem 'clockwork'
```

```ruby
# clock.rb
require 'clockwork'
require './config/boot'
require './config/environment'

module Clockwork
  every(1.day, 'daily.cleanup', at: '03:00') do
    CleanupJob.perform_later
  end
  
  every(1.hour, 'hourly.sync') do
    SyncDataJob.perform_later
  end
  
  every(1.week, 'weekly.report', at: 'Monday 09:00') do
    WeeklyReportJob.perform_later
  end
end
```

```bash
# Ejecutar
bundle exec clockwork clock.rb
```

---

## Testing de Jobs

### Configuracion para Tests

```ruby
# config/environments/test.rb
Rails.application.configure do
  # Ejecutar jobs inmediatamente
  config.active_job.queue_adapter = :inline
  
  # O usar test adapter para inspeccionar la cola
  config.active_job.queue_adapter = :test
end
```

### Tests con RSpec

```ruby
# spec/jobs/send_welcome_email_job_spec.rb
require 'rails_helper'

RSpec.describe SendWelcomeEmailJob, type: :job do
  include ActiveJob::TestHelper
  
  let(:user) { create(:user) }
  
  describe '#perform' do
    it 'envia el email de bienvenida' do
      expect {
        described_class.perform_now(user)
      }.to change { ActionMailer::Base.deliveries.count }.by(1)
    end
  end
  
  describe 'encolamiento' do
    it 'se encola correctamente' do
      expect {
        described_class.perform_later(user)
      }.to have_enqueued_job(described_class).with(user)
    end
    
    it 'se encola en la cola correcta' do
      expect {
        described_class.perform_later(user)
      }.to have_enqueued_job.on_queue('mailers')
    end
    
    it 'se programa para el futuro' do
      expect {
        described_class.set(wait: 1.hour).perform_later(user)
      }.to have_enqueued_job.at(1.hour.from_now)
    end
  end
  
  describe 'reintentos' do
    it 'reintenta en caso de error de red' do
      allow(UserMailer).to receive(:welcome).and_raise(Net::OpenTimeout)
      
      expect {
        described_class.perform_now(user)
      }.to have_enqueued_job(described_class)
    end
  end
end
```

### Tests con Minitest

```ruby
# test/jobs/send_welcome_email_job_test.rb
require 'test_helper'

class SendWelcomeEmailJobTest < ActiveJob::TestCase
  test 'envia email' do
    user = users(:one)
    
    assert_emails 1 do
      SendWelcomeEmailJob.perform_now(user)
    end
  end
  
  test 'se encola correctamente' do
    user = users(:one)
    
    assert_enqueued_with(job: SendWelcomeEmailJob, args: [user]) do
      SendWelcomeEmailJob.perform_later(user)
    end
  end
  
  test 'ejecuta todos los jobs encolados' do
    user = users(:one)
    
    SendWelcomeEmailJob.perform_later(user)
    SendFollowUpJob.perform_later(user)
    
    assert_enqueued_jobs 2
    
    perform_enqueued_jobs
    
    assert_performed_jobs 2
  end
end
```

### Helpers de Testing

```ruby
# spec/rails_helper.rb
RSpec.configure do |config|
  config.include ActiveJob::TestHelper
  
  config.around(:each, :perform_jobs) do |example|
    perform_enqueued_jobs do
      example.run
    end
  end
end

# Uso
describe 'feature', :perform_jobs do
  it 'ejecuta los jobs' do
    # Los jobs se ejecutan inmediatamente
  end
end
```

---

## Buenas Practicas

### 1. Jobs Pequenos e Idempotentes

```ruby
# MAL: Job grande que hace muchas cosas
class DoEverythingJob < ApplicationJob
  def perform(user)
    send_email(user)
    process_image(user)
    sync_data(user)
    notify_admin(user)
  end
end

# BIEN: Jobs pequenos y enfocados
class SendWelcomeEmailJob < ApplicationJob
  def perform(user)
    UserMailer.welcome(user).deliver_now
  end
end

class ProcessAvatarJob < ApplicationJob
  def perform(user)
    user.process_avatar!
  end
end
```

### 2. Pasar IDs, No Objetos Complejos

```ruby
# MAL: Objetos grandes serializados
class ProcessOrderJob < ApplicationJob
  def perform(order, items, payment_info)
    # order puede cambiar entre encolado y ejecucion
  end
end

# BIEN: Pasar IDs y cargar datos frescos
class ProcessOrderJob < ApplicationJob
  def perform(order_id)
    order = Order.find(order_id)  # Datos actuales
    # Procesar...
  end
end
```

### 3. Manejar Records Eliminados

```ruby
class SendNotificationJob < ApplicationJob
  discard_on ActiveRecord::RecordNotFound
  
  def perform(user_id)
    user = User.find(user_id)
    # Si el usuario fue eliminado, el job se descarta
  end
end

# Alternativa: Verificar existencia
class SendNotificationJob < ApplicationJob
  def perform(user_id)
    user = User.find_by(id: user_id)
    return unless user  # Salir silenciosamente
    
    # Procesar...
  end
end
```

### 4. Timeouts y Limites

```ruby
class LongRunningJob < ApplicationJob
  # Timeout de 5 minutos
  sidekiq_options lock: :while_executing, lock_ttl: 5.minutes
  
  def perform(data_id)
    Timeout.timeout(270) do  # 4.5 minutos (margin)
      process_data(data_id)
    end
  rescue Timeout::Error
    Rails.logger.error "Job timeout para data_id: #{data_id}"
    # Particionar y re-encolar
    partition_and_reenqueue(data_id)
  end
end
```

### 5. Logging Estructurado

```ruby
class ImportDataJob < ApplicationJob
  def perform(file_id)
    Rails.logger.tagged("ImportDataJob", "file:#{file_id}") do
      Rails.logger.info "Iniciando importacion"
      
      begin
        result = import(file_id)
        Rails.logger.info "Completado: #{result[:count]} registros"
      rescue => e
        Rails.logger.error "Error: #{e.message}"
        raise
      end
    end
  end
end
```

### 6. Monitoreo de Metricas

```ruby
class MetricJob < ApplicationJob
  around_perform :track_metrics
  
  private
  
  def track_metrics
    start_time = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    
    yield
    
    duration = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start_time
    
    StatsD.timing("jobs.#{self.class.name.underscore}.duration", duration * 1000)
    StatsD.increment("jobs.#{self.class.name.underscore}.success")
  rescue => e
    StatsD.increment("jobs.#{self.class.name.underscore}.failure")
    raise
  end
end
```

---

## Ejercicios Practicos

### Ejercicio 1: Job de Envio de Email

```ruby
# app/jobs/send_book_notification_job.rb
class SendBookNotificationJob < ApplicationJob
  queue_as :mailers
  
  retry_on Net::SMTPError, wait: 1.minute, attempts: 3
  discard_on ActiveRecord::RecordNotFound
  
  def perform(book_id, notification_type)
    book = Book.find(book_id)
    
    case notification_type.to_sym
    when :new_book
      BookMailer.new_book_notification(book).deliver_now
    when :updated
      BookMailer.book_updated(book).deliver_now
    when :featured
      BookMailer.featured_book(book).deliver_now
    else
      Rails.logger.warn "Tipo de notificacion desconocido: #{notification_type}"
    end
    
    Rails.logger.info "Notificacion '#{notification_type}' enviada para libro #{book_id}"
  end
end

# Uso en el controlador
class BooksController < ApplicationController
  def create
    @book = Book.new(book_params)
    
    if @book.save
      SendBookNotificationJob.perform_later(@book.id, :new_book)
      redirect_to @book, notice: 'Libro creado'
    else
      render :new
    end
  end
end
```

### Ejercicio 2: Job de Procesamiento de Imagenes

```ruby
# app/jobs/process_book_cover_job.rb
class ProcessBookCoverJob < ApplicationJob
  queue_as :media
  
  retry_on MiniMagick::Error, wait: 30.seconds, attempts: 3
  discard_on ActiveRecord::RecordNotFound
  
  def perform(book_id)
    book = Book.find(book_id)
    return unless book.cover.attached?
    
    Rails.logger.info "Procesando portada del libro #{book_id}"
    
    # Generar variantes
    generate_variants(book)
    
    # Actualizar estado
    book.update!(cover_processed: true)
    
    Rails.logger.info "Portada procesada para libro #{book_id}"
  end
  
  private
  
  def generate_variants(book)
    # Thumbnail
    book.cover.variant(resize_to_fill: [100, 150]).processed
    
    # Medium
    book.cover.variant(resize_to_limit: [300, 450]).processed
    
    # Large
    book.cover.variant(resize_to_limit: [600, 900]).processed
  end
end
```

### Ejercicio 3: Job de Importacion CSV

```ruby
# app/jobs/import_books_job.rb
class ImportBooksJob < ApplicationJob
  queue_as :imports
  
  # Solo una importacion a la vez por archivo
  limits_concurrency to: 1, key: ->(file_id) { "import_#{file_id}" }
  
  def perform(import_file_id)
    import = ImportFile.find(import_file_id)
    import.update!(status: :processing, started_at: Time.current)
    
    results = { success: 0, errors: [] }
    
    CSV.foreach(import.file.download, headers: true) do |row|
      begin
        Book.create!(
          title: row['title'],
          author: row['author'],
          published_year: row['year'].to_i,
          description: row['description']
        )
        results[:success] += 1
      rescue => e
        results[:errors] << { row: row.to_h, error: e.message }
      end
    end
    
    import.update!(
      status: :completed,
      completed_at: Time.current,
      results: results
    )
    
    # Notificar al usuario
    ImportMailer.completed(import).deliver_later
    
  rescue => e
    import.update!(status: :failed, error_message: e.message)
    raise
  end
end

# Modelo
class ImportFile < ApplicationRecord
  has_one_attached :file
  
  enum status: { pending: 0, processing: 1, completed: 2, failed: 3 }
end
```

### Ejercicio 4: Job con Batch Processing

```ruby
# app/jobs/batch_update_job.rb
class BatchUpdateJob < ApplicationJob
  queue_as :default
  
  BATCH_SIZE = 100
  
  def perform(category_id, new_status)
    category = Category.find(category_id)
    books = category.books.where.not(status: new_status)
    
    total = books.count
    processed = 0
    
    books.find_in_batches(batch_size: BATCH_SIZE) do |batch|
      batch.each do |book|
        book.update!(status: new_status)
        processed += 1
      end
      
      # Reportar progreso
      progress = (processed.to_f / total * 100).round(1)
      Rails.logger.info "BatchUpdateJob: #{progress}% completado (#{processed}/#{total})"
      
      # Evitar sobrecargar la BD
      sleep(0.1)
    end
    
    Rails.logger.info "BatchUpdateJob completado: #{processed} libros actualizados"
  end
end
```

### Ejercicio 5: Job de Sincronizacion con API Externa

```ruby
# app/jobs/sync_external_api_job.rb
class SyncExternalApiJob < ApplicationJob
  queue_as :webhooks
  
  retry_on Faraday::TimeoutError, wait: :polynomially_longer, attempts: 5
  retry_on Faraday::ConnectionFailed, wait: 1.minute, attempts: 3
  
  discard_on ExternalApi::NotFoundError
  
  def perform(book_id)
    book = Book.find(book_id)
    
    Rails.logger.info "Sincronizando libro #{book_id} con API externa"
    
    # Llamar a la API
    client = ExternalApi::Client.new
    response = client.sync_book(
      isbn: book.isbn,
      title: book.title,
      author: book.author
    )
    
    # Actualizar con datos de respuesta
    book.update!(
      external_id: response[:id],
      synced_at: Time.current,
      sync_status: :synced
    )
    
    Rails.logger.info "Libro #{book_id} sincronizado: external_id=#{response[:id]}"
    
  rescue ExternalApi::RateLimitError => e
    # Re-encolar con delay basado en el header de la API
    wait_time = e.retry_after || 60
    self.class.set(wait: wait_time.seconds).perform_later(book_id)
  end
end

# Servicio de API
module ExternalApi
  class Client
    include HTTParty
    base_uri 'https://api.example.com/v1'
    
    def sync_book(data)
      response = self.class.post('/books', body: data.to_json, headers: headers)
      
      case response.code
      when 200, 201
        response.parsed_response.symbolize_keys
      when 404
        raise NotFoundError, "Libro no encontrado"
      when 429
        raise RateLimitError.new(response.headers['Retry-After'].to_i)
      else
        raise ApiError, "Error #{response.code}: #{response.body}"
      end
    end
    
    private
    
    def headers
      {
        'Content-Type' => 'application/json',
        'Authorization' => "Bearer #{ENV['EXTERNAL_API_KEY']}"
      }
    end
  end
  
  class ApiError < StandardError; end
  class NotFoundError < ApiError; end
  
  class RateLimitError < ApiError
    attr_reader :retry_after
    
    def initialize(retry_after = nil)
      @retry_after = retry_after
      super("Rate limit excedido")
    end
  end
end
```

---

## Resumen

### Cuando Usar Cada Adaptador

| Situacion | Adaptador Recomendado |
|-----------|----------------------|
| Desarrollo local | Async / Solid Queue |
| Testing | Inline / :test |
| Produccion pequena | Good Job / Solid Queue |
| Produccion media | Solid Queue |
| Alto volumen | Sidekiq |
| Sin Redis | Solid Queue / Good Job |
| Con Redis existente | Sidekiq |

### Checklist de Produccion

- [ ] Configurar adaptador apropiado
- [ ] Definir colas con prioridades
- [ ] Implementar reintentos y manejo de errores
- [ ] Configurar monitoreo (metricas, logs, alertas)
- [ ] Implementar dead letter queue
- [ ] Tests para jobs criticos
- [ ] Documentar jobs y sus dependencias
- [ ] Configurar timeouts apropiados
- [ ] Plan para jobs fallidos (retry manual)

---

## Referencias

- [Rails Guides - Active Job](https://guides.rubyonrails.org/active_job_basics.html)
- [Sidekiq Wiki](https://github.com/mperham/sidekiq/wiki)
- [Solid Queue](https://github.com/basecamp/solid_queue)
- [Good Job](https://github.com/bensheldon/good_job)
- [Delayed Job](https://github.com/collectiveidea/delayed_job)
