# The course, student, enrollment and instructor scaffolds from the first
# sprint were never part of NYU Pay and nothing reads these tables any more.
class DropCourseScaffoldTables < ActiveRecord::Migration[8.1]
  def up
    drop_table :enrollments
    drop_table :courses
    drop_table :students
    drop_table :instructors
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
