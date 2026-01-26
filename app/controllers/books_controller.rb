class BooksController < ApplicationController
  before_action :authenticate_user!
  before_action :set_book, only: %i[ show edit update destroy ]

  # GET /books or /books.json
  def index
    @books = Book.all
    # ============================================
    # USO DE SCOPES EN EL CONTROLADOR
    # ============================================

    # Empezamos con todos los libros del usuario actual
    @books = Book.by_user(current_user)
    @books = @books.order(created_at: :desc)
    # Aplicar scope de búsqueda si hay query
    # Usa el scope: search(query) que busca en título, autor y descripción
    if params[:q].present?
      @books = @books.search(params[:q])
    end

    # Aplicar filtro por categoría
    # Usa el scope: joins con categories
    if params[:category_id].present?
      @books = @books.joins(:categories).where(categories: { id: params[:category_id] })
    end

    # Aplicar filtro por año de publicación
    # Usa el scope: published_in(year)
    if params[:year].present?
      @books = @books.published_in(params[:year])
    end

    # Aplicar filtro de tiempo
    # Usa scopes: created_today, created_this_week, created_this_month
    case params[:time_filter]
    when "today"
      @books = @books.created_today
    when "week"
      @books = @books.created_this_week
    when "month"
      @books = @books.created_this_month
    end

    # Aplicar ordenamiento
    # Usa scopes: recent, oldest, alphabetical
    case params[:sort]
    when "oldest"
      @books = @books.oldest
    when "alphabetical"
      @books = @books.alphabetical
    when "year_desc"
      @books = @books.order(published_year: :desc)
    when "year_asc"
      @books = @books.order(published_year: :asc)
    else
      @books = @books.recent  # Por defecto: más recientes primero
    end

    # Datos para los filtros en la vista
    @categories = Category.alphabetical
    @years = Book.by_user(current_user).distinct.pluck(:published_year).compact.sort.reverse

    # Estadísticas usando scopes
    @stats = {
      total: Book.by_user(current_user).count,
      this_week: Book.by_user(current_user).created_this_week.count,
      this_month: Book.by_user(current_user).created_this_month.count,
      with_categories: Book.by_user(current_user).with_categories.count,
      without_categories: Book.by_user(current_user).without_categories.count
    }
  end

  # GET /books/1 or /books/1.json
  def show
  end

  # GET /books/new
  def new
    @book = Book.new
    @categories = Category.all
  end

  # GET /books/1/edit
  def edit
    @categories = Category.all
  end

  # POST /books ocategoriesr /books.json
  def create
    @book = Book.new(book_params)
    @book.user = current_user

    respond_to do |format|
      if @book.save
        format.html { redirect_to @book, notice: "Book was successfully created." }
        format.json { render :show, status: :created, location: @book }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @book.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /books/1 or /books/1.json
  def update
    respond_to do |format|
      if @book.update(book_params)
        format.html { redirect_to @book, notice: "Book was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @book }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @book.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /books/1 or /books/1.json
  def destroy
    @book.destroy!

    respond_to do |format|
      format.html { redirect_to books_path, notice: "Book was successfully destroyed.", status: :see_other }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_book
      @book = Book.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def book_params
      params.expect(book: [ :title, :author, :description, :published_year, :isbn, category_ids: [] ])
    end
end
