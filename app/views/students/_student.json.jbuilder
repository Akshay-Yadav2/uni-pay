json.extract! student, :id, :name, :email, :age, :active, :created_at, :updated_at
json.url student_url(student, format: :json)
