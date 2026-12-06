class ApplicationJob < ActiveJob::Base
  # Automatically retry jobs that encountered a deadlock
  # retry_on ActiveRecord::Deadlocked

  # Most jobs are safe to ignore if the underlying records are no longer available
  # (for example: a character was deleted before Hearth started drawing them, or a chat was deleted
  # before the mentor checked what to remember). Then the job quietly does nothing.
  discard_on ActiveJob::DeserializationError
end
