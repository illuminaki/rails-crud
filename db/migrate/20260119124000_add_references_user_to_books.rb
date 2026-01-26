class AddReferencesUserToBooks < ActiveRecord::Migration[8.0]
  def down
    remove_reference :books, :user, foreign_key: true
  end

  def up
    # 1. Agregar la referencia permitiendo NULL temporalmente
    add_reference :books, :user, null: true, foreign_key: true

    # 2. Asignar user_id = 1 a todos los libros existentes
    Book.update_all(user_id: 1)

    # 3. Cambiar la columna a NOT NULL
    change_column_null :books, :user_id, false
  end
end
