# frozen_string_literal: true

module OpenProject::Automatio
  # Hands the question over. The answer is fetched by FetchJob, so no worker waits.
  class AskJob < Job
    retry_on(Client::Passing, wait: 30.seconds, attempts: 5) { |job, error| Answer.write(job.arguments.first, error.message) }

    def perform(journal)
      question = Question.new(journal)
      return Answer.write(journal, I18n.t("automatio.errors.limit", count: Settings.questions_per_day)) if question.over_limit?

      started = Client.new.start(question.goal, question.idempotency_key)
      FetchJob.set(wait: FetchJob::PAUSE).perform_later(journal, started.fetch("jobId"), FetchJob::LONGEST.from_now.to_i)
    rescue Client::Passing
      raise
    rescue Client::Error => e
      Answer.write(journal, e.message)
    end
  end
end
