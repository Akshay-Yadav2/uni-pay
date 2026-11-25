require "net/http"

module Twilio
  # The one place that opens a socket to Twilio. Clients take a transport so
  # their specs can record requests instead of making them.
  class HttpTransport
    Response = Struct.new(:code, :body, keyword_init: true) do
      def success?
        (200..299).cover?(code)
      end

      # Twilio answers errors in JSON, but a proxy in between may not.
      def json
        JSON.parse(body)
      rescue JSON::ParserError
        {}
      end
    end

    OPEN_TIMEOUT = 5
    READ_TIMEOUT = 10

    def post(url, username:, password:, form: nil, json: nil)
      uri = URI(url)
      request = Net::HTTP::Post.new(uri)
      request.basic_auth(username, password)

      if json
        request["Content-Type"] = "application/json"
        request.body = JSON.generate(json)
      else
        request.set_form_data(form)
      end

      response = Net::HTTP.start(uri.host, uri.port, use_ssl: true,
                                 open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT) do |http|
        http.request(request)
      end

      Response.new(code: response.code.to_i, body: response.body.to_s)
    end
  end
end
