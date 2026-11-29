# frozen_string_literal: true

# Personalizzazione Miss Revolution dell'interfaccia del firmatario.
# Questo file non cambia firma, audit trail, PDF, webhook o API.
module Missrevolution
  REPOSITORY_URL = 'https://github.com/AutomatikoAgency/missrevolution-firma'
  SOURCE_REF_FILE = Rails.root.join('config/missrevolution_source_ref')
  SIGNER_LOCALE = :it

  def self.signer_controller?(name)
    name.start_with?('submit_form', 'start_form') ||
      %w[submissions_preview send_submission_email].include?(name)
  end

  module_function

  # Indirizzo del sorgente esatto dell'immagine in esecuzione (AGPL, sezione 13).
  # Il file lo scrive la build con il tag; senza file si indica il ramo.
  def source_url
    @source_url ||= begin
      ref = SOURCE_REF_FILE.exist? ? SOURCE_REF_FILE.read.strip : ''
      ref.match?(/\A[\w.\-]+\z/) ? "#{REPOSITORY_URL}/tree/#{ref}" : REPOSITORY_URL
    end
  end
end
