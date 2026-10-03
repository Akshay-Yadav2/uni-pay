json.extract! course, :id, :title, :code, :description, :credits, :created_at, :updated_at
json.url course_url(course, format: :json)
