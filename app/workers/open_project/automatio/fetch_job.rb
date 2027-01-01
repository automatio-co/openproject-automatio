# frozen_string_literal: true

module OpenProject::Automatio
  # Looks for the answer every few seconds. Each look is a job of its own, so a restart of OpenProject loses nothing.
  class FetchJob < Job
    PAUSE = 10.seconds
    LONGEST = 1.hour

    def perform(journal, id, ends_at)
      state = look(id)
      return Answer.write(journal, text(state)) if state && state["status"] != "running"
      return Answer.write(journal, I18n.t("automatio.errors.too_long")) if Time.current.to_i > ends_at

      self.class.set(wait: PAUSE).perform_later(journal, id, ends_at)
    rescue Client::Error => e
      Answer.write(journal, e.message)
    end

    private

    # A look without an answer is repeated by the next one.
    def look(id)
      Client.new.job(id)
    rescue Client::Passing
      nil
    end

    def text(state)
      return I18n.t("automatio.errors.ended", status: state["status"]) if state["status"] != "completed"

      state["result"].presence || I18n.t("automatio.errors.empty")
    end
  end
end
