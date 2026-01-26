class CategoriesController < ApplicationController
  before_action :set_category, only: %i[ show edit update destroy ]

  # GET /categories or /categories.json
  def index
    # ============================================
    # USO DE SCOPES EN EL CONTROLADOR
    # ============================================

    @categories = Category.all

    # Aplicar búsqueda por nombre
    # Usa el scope: search_by_name(text)
    if params[:q].present?
      @categories = @categories.search_by_name(params[:q])
    end

    # Aplicar filtro por estado de libros
    # Usa scopes: with_books, without_books
    case params[:filter]
    when "with_books"
      @categories = @categories.with_books
    when "without_books"
      @categories = @categories.without_books
    end

    # Aplicar ordenamiento
    # Usa scopes: alphabetical, recent, popular
    case params[:sort]
    when "recent"
      @categories = @categories.recent
    when "popular"
      @categories = @categories.popular
    when "books_count"
      @categories = @categories.popular
    else
      @categories = @categories.alphabetical  # Por defecto: orden alfabético
    end

    # Estadísticas usando scopes
    @stats = {
      total: Category.count,
      with_books: Category.with_books.count,
      without_books: Category.without_books.count,
      popular: Category.with_at_least_books(3).count
    }
  end

  # GET /categories/1 or /categories/1.json
  def show
  end

  # GET /categories/new
  def new
    @category = Category.new
  end

  # GET /categories/1/edit
  def edit
  end

  # POST /categories or /categories.json
  def create
    @category = Category.new(category_params)

    respond_to do |format|
      if @category.save
        format.html { redirect_to @category, notice: "Category was successfully created." }
        format.json { render :show, status: :created, location: @category }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @category.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /categories/1 or /categories/1.json
  def update
    respond_to do |format|
      if @category.update(category_params)
        format.html { redirect_to @category, notice: "Category was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @category }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @category.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /categories/1 or /categories/1.json
  def destroy
    @category.destroy!

    respond_to do |format|
      format.html { redirect_to categories_path, notice: "Category was successfully destroyed.", status: :see_other }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_category
      @category = Category.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def category_params
      params.expect(category: [ :name ])
    end
end
