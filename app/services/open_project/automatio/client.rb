# frozen_string_literal: true

require "net/http"

module OpenProject::Automatio
  # Calls to the Automatio API (https://automatio.ai/api-docs). No call waits for the end of a job.
  class Client
    # Fixed on purpose: no setting can send a key to another address.
    BASE_URL = "https://automatio.ai/api/v1"

    class Error < StandardError; end
    # No answer, too many requests, or a fault of the server: worth another try.
    class Passing < Error; end
    class WrongKey < Error; end

    def initialize(key = Settings.api_key)
      @key = key.to_s.strip
    end

    def check_key = request(Net::HTTP::Get, "/me")

    # The same idempotency key always means the same job, so a second try never starts a second one.
    def start(goal, idempotency_key)
      request(Net::HTTP::Post, "/agent", goal:, idempotencyKey: idempotency_key)
    end

    def job(id) = request(Net::HTTP::Get, "/agent/#{ERB::Util.url_encode(id)}")

    private

    def request(verb, path, body = nil)
      raise WrongKey, I18n.t("automatio.errors.no_key") if @key.empty?

      response = exchange(verb, URI(BASE_URL + path), body)
      answer = parse(response.body)
      return answer if response.is_a?(Net::HTTPSuccess) && answer

      refuse(response.code.to_i, answer)
    end

    # Net::HTTP follows no redirects, so the key goes to this address only.
    def exchange(verb, uri, body)
      message = verb.new(uri, "Authorization" => "Bearer #{@key}",
                              "Accept" => "application/json",
                              "User-Agent" => "openproject-automatio/#{VERSION}")
      if body
        message["Content-Type"] = "application/json"
        message.body = body.to_json
      end
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 10, read_timeout: 30) { |http| http.request(message) }
    rescue SystemCallError, SocketError, Timeout::Error, OpenSSL::SSL::SSLError, IOError, Net::ProtocolError
      raise Passing, I18n.t("automatio.errors.not_reached")
    end

    def parse(text)
      answer = JSON.parse(text.to_s)
      answer if answer.is_a?(Hash)
    rescue JSON::ParserError
      nil
    end

    def refuse(status, answer)
      raise WrongKey, I18n.t("automatio.errors.wrong_key") if status == 401

      remedy = answer&.dig("remedy")
      words = [answer&.dig("error"), remedy.is_a?(Hash) ? remedy["action"] : nil].grep(String).compact_blank
      words = [I18n.t("automatio.errors.code", code: status)] if words.empty?
      raise (status == 429 || status >= 500 ? Passing : Error), words.join(" ")
    end
  end
end
