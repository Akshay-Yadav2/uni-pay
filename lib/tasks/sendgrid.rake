namespace :sendgrid do
  desc "Demo feature 18: post a signed SendGrid delivery event for the newest sent receipt. " \
       "bin/rails \"sendgrid:demo_event[delivered]\" (or deferred, bounce, dropped; optional receipt id)"
  task :demo_event, %i[event receipt_id] => :environment do |_task, args|
    result = Sendgrid::DemoEvent.new(event: args[:event] || "delivered", receipt_id: args[:receipt_id]).call
    puts result.message
    exit(1) unless result.ok?
  end
end
