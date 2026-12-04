class AddUniqueIndexToDailyCheckins < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  INDEX_NAME = "index_checkins_on_student_vehicle_date"

  def up
    duplicates = select_value(<<~SQL.squish)
      SELECT 1
      FROM checkins
      WHERE date IS NOT NULL
      GROUP BY student_id, vehicle_id, date
      HAVING COUNT(*) > 1
      LIMIT 1
    SQL

    if duplicates
      raise ActiveRecord::MigrationError,
        "Duplicate daily check-ins exist; resolve them before adding #{INDEX_NAME}. No rows were changed."
    end

    add_index :checkins, [ :student_id, :vehicle_id, :date ],
      unique: true,
      where: "date IS NOT NULL",
      algorithm: :concurrently,
      name: INDEX_NAME
  end

  def down
    remove_index :checkins, name: INDEX_NAME, algorithm: :concurrently
  end
end
