#!/usr/bin/env ruby
# Validate the metadata Apple actually extracted, before uploading the binary.
# This format is checked against the pinned Xcode 27.0 SDK; fail closed on changes.
require 'json'

module MarbleIntentAuthentication
  TRAINING_QUERIES = %w[
    CheckRepRecordIntent LastExerciseIntent StrengthTrendIntent WeeklyProgressIntent NextSetIntent
    LastCategoryIntent MonthlyTrainingIntent TrainingComparisonIntent SprintRecordIntent ExerciseBestIntent
    RankExercisesIntent TrainingTotalsIntent CompletedWorkoutsIntent
  ].freeze

  REQUIRED_ACTIONS = (TRAINING_QUERIES + %w[
    ShowTrainingSetIntent ReviewWorkoutAnalysisIntent TrainingSnippet AskMarbleIntent PrepareWorkoutAnalysisIntent
    LogSetIntent LogLastSetAgainIntent CorrectLoggedSetIntent FindWorkoutsIntent
    StartWorkoutIntent FinishWorkoutIntent OpenWorkoutSessionIntent OpenExerciseIntent
    ReviewRepeatedWorkoutIntent ReviewWorkoutTextIntent ReviewWorkoutFileIntent StartRestIntent
  ]).freeze

  # Check the compiled shortcut, not just the Swift source. A registered action
  # without an invocation phrase cannot answer the corresponding Siri question.
  ASK_PHRASES = [
    'Ask ${applicationName} about my training',
    'What is my one rep best on ${single} in ${applicationName}',
    'What was my most repeated exercise ${frequencyPeriod} in ${applicationName}',
    'When did I last ${lastLift} in ${applicationName}',
    'What is my estimated max on ${estimate} in ${applicationName}',
    'How many workouts did I finish ${workoutPeriod} in ${applicationName}',
    'How many days did I train ${totalsPeriod} in ${applicationName}',
    'Which exercise had the most volume ${volumePeriod} in ${applicationName}'
  ].freeze

  def self.verify(metadata)
    actions = metadata.fetch('actions')
    REQUIRED_ACTIONS.each do |name|
      action = actions.fetch(name)
      unless action['isAuthPolExplicit'] == true && [1, 2].include?(action['authenticationPolicy'])
        raise "#{name} must explicitly require authentication in extracted App Intents metadata"
      end
    end
    shortcut = metadata.fetch('autoShortcuts').find { |item| item['actionIdentifier'] == 'AskMarbleIntent' }
    raise 'Missing Ask Marble App Shortcut' unless shortcut
    missing = ASK_PHRASES - shortcut.fetch('phraseTemplates').map { |phrase| phrase.fetch('key') }
    raise "Missing Ask Marble phrases: #{missing.join(', ')}" unless missing.empty?
  end
end

if $PROGRAM_NAME == __FILE__
  abort 'Usage: verify_intent_authentication.rb APP_BUNDLE' unless ARGV.length == 1
  begin
    path = File.join(ARGV.fetch(0), 'Metadata.appintents', 'extract.actionsdata')
    MarbleIntentAuthentication.verify(JSON.parse(File.read(path)))
    puts 'Verified private action authentication and Ask Marble phrases in extracted metadata.'
  rescue StandardError => error
    abort "Intent authentication verification failed: #{error.message}"
  end
end
