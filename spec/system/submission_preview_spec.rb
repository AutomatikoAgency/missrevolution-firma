# frozen_string_literal: true

RSpec.describe 'Submission Preview' do
  let(:account) { create(:account) }
  let(:user) { create(:user, account:) }
  let(:template) { create(:template, account:, author: user) }

  context 'when not submitted' do
    let(:submission) { create(:submission, :with_submitters, template:, created_by_user: user) }

    context 'when user is signed in' do
      before do
        sign_in(user)

        visit submissions_preview_path(slug: submission.slug)
      end

      it 'completes the form' do
        expect(page).to have_content('Non ancora completato')
      end
    end

    context 'when user is not signed in' do
      context 'when submission is not completed' do
        before do
          create(:encrypted_config, account:, key: EncryptedConfig::EMAIL_SMTP_KEY, value: '{}')

          submission.submitters.each { |s| s.update(completed_at: 1.day.ago) }
          Submissions.maybe_update_completed_at(submission)

          visit submissions_preview_path(slug: submission.slug)
        end

        it "sends a copy to the submitter's email" do
          fill_in 'Email', with: submission.submitters.first.email
          click_button 'Ricevi una copia via email'

          expect(page).to have_content('Email inviata')
        end

        it 'explains when a recent copy prevents sending another email' do
          submitter = submission.submitters.first
          EmailEvent.create!(event_type: 'send', tag: 'submitter_documents_copy', email: submitter.email,
                             event_datetime: Time.current, emailable: submitter, message_id: SecureRandom.uuid)

          fill_in 'Email', with: submitter.email
          click_button 'Ricevi una copia via email'

          expect(page).to have_content('Il link è già nella tua email')
          expect(page).to have_no_content('Email inviata')
        end

        it 'shows an error for an email not associated with the submission' do
          fill_in 'Email', with: 'john.due@example.com'
          click_button 'Ricevi una copia via email'

          expect(page).to have_field('Email', with: 'john.due@example.com')
          expect(page).to have_content("Scrivi l'indirizzo email con cui hai firmato il documento.")
        end
      end

      it "doesn't display the email form if SMTP is not configured" do
        submission.submitters.each { |s| s.update(completed_at: 1.day.ago) }
        Submissions.maybe_update_completed_at(submission)

        visit submissions_preview_path(slug: submission.slug)

        expect(page).to have_content(template.name)
        expect(page).not_to have_field('Email')
        expect(page).not_to have_content('Ricevi una copia via email')
      end
    end
  end
end
