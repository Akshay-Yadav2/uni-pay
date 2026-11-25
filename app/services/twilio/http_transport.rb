require "net/http"

module Twilio
  # The one place that opens a socket to Twilio. Clients take a transport so
  # their specs can record requests instead of making them.
  class HttpTransport
    Response = Struct.new(:code, :body, :headers, keyword_init: true) do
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

    # Twilio authenticates with basic auth (account SID and token); SendGrid
    # with its API key as a bearer token.
    def post(url, username: nil, password: nil, bearer: nil, form: nil, json: nil)
      uri = URI(url)
      request = Net::HTTP::Post.new(uri)
      if bearer
        request["Authorization"] = "Bearer #{bearer}"
      else
        request.basic_auth(username, password)
      end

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

      Response.new(code: response.code.to_i, body: response.body.to_s, headers: response.to_hash.transform_values(&:first))
    end
  end
end
