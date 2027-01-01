# frozen_string_literal: true

require_relative "lib/open_project/automatio/version"

Gem::Specification.new do |s|
  s.name = "openproject-automatio"
  s.version = OpenProject::Automatio::VERSION
  s.authors = ["Automatio"]
  s.email = "support@automatio.ai"
  s.homepage = "https://github.com/automatio-co/openproject-automatio"
  s.summary = "OpenProject plugin: ask an AI agent with a web search from the comments of a work package"
  s.description = "Write a comment that starts with @automatio and a question. An AI agent at automatio.ai, a large language model with a web search, " \
                  "looks it up, and the answer with its sources appears as the next comment. Needs OpenProject."
  s.license = "GPL-3.0-only"
  s.required_ruby_version = ">= 3.4"
  s.metadata = {
    "homepage_uri" => s.homepage,
    "source_code_uri" => s.homepage,
    "bug_tracker_uri" => "#{s.homepage}/issues",
    "changelog_uri" => "#{s.homepage}/releases",
    "rubygems_mfa_required" => "true"
  }
  s.files = Dir["{app,config,lib}/**/*", "LICENSE", "README.md"]
end
