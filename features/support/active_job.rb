# Acceptance scenarios assert on mail that a background job sends, so jobs run
# inline here rather than sitting in the queue.
ActiveJob::Base.queue_adapter = :inline
