# frozen_string_literal: true

module OpenProject::Automatio
  # Writes a comment below the question.
  module Answer
    module_function

    def write(journal, text)
      question = Question.new(journal)
      notes = "#{quote(question.words)}\n\n#{harmless(text)}\n\n_#{I18n.t('automatio.footer')}_"
      service = AddWorkPackageNoteService.new(user: Settings.account, work_package: question.work_package)
      # The right to ask was checked for the person who asked. The account has no role in any project.
      service.contract_class = EmptyContract
      # An answer to an internal comment is internal too.
      result = service.call(notes, internal: journal.internal?)
      raise "The comment was not saved: #{result.errors.full_messages.join(', ')}" if result.failure?
    end

    def quote(words)
      harmless(words.truncate(300)).gsub(/^/, "> ")
    end

    # Text from the web may not run macros, mention people, link to work packages by their number or load pictures.
    def harmless(text)
      text.to_s
          .gsub(/<(?=[a-z\/!])/i, "&lt;")
          .gsub("![", "[")
          .gsub(/#(?=\d)/, "#\u200B")
          .gsub("{{", "{\u200B{")
    end
  end
end
