# frozen_string_literal: true

module OpenProject::Automatio
  # Comments are written in the language of the OpenProject, as nobody is signed in here.
  class Job < ::ApplicationJob
    discard_on ActiveJob::DeserializationError
    around_perform { |_job, block| I18n.with_locale(Setting.default_language, &block) }
  end
end
