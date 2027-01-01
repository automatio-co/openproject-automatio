# frozen_string_literal: true

module OpenProject::Automatio
  # The settings of the plugin. The key is stored encrypted and is never shown again.
  module Settings
    module_function

    def read
      (Setting.plugin_openproject_automatio || {}).to_h.stringify_keys
    end

    def write(changes)
      Setting.plugin_openproject_automatio = read.merge(changes.stringify_keys)
    end

    def api_key
      ENV["AUTOMATIO_API_KEY"].presence || decrypt(read["api_key"])
    end

    def api_key=(key)
      write("api_key" => encryptor.encrypt_and_sign(key))
    end

    def send_work_package?
      ActiveModel::Type::Boolean.new.cast(read["send_work_package"]) == true
    end

    def questions_per_day
      read["questions_per_day"].to_i
    end

    # Comments and reactions of the plugin come from an account of its own. Nobody can sign in with it.
    def account
      ServiceAccount.find_by(id: read["account_id"]) || create_account
    end

    def create_account
      ServiceAccount.transaction do
        OpenProject::Mutex.with_advisory_lock(ServiceAccount, "automatio_account", transaction: true) do
          Setting.clear_cache
          ServiceAccount.find_by(id: read["account_id"]) ||
            ServiceAccount.create!(lastname: "Automatio").tap { |account| write("account_id" => account.id) }
        end
      end
    end

    # A key that was encrypted with another SECRET_KEY_BASE has to be entered again.
    def decrypt(text)
      text.present? ? encryptor.decrypt_and_verify(text) : nil
    rescue ActiveSupport::MessageEncryptor::InvalidMessage, ActiveSupport::MessageVerifier::InvalidSignature
      nil
    end

    def encryptor
      ActiveSupport::MessageEncryptor.new(Rails.application.key_generator.generate_key("openproject-automatio", 32))
    end
  end
end
