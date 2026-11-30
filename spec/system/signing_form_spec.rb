# frozen_string_literal: true

RSpec.describe 'Signing Form' do
  let(:account) { create(:account) }
  let(:author) { create(:user, account:) }

  context 'when the template form link is opened' do
    let(:template) do
      create(:template, shared_link: true, account:, author:, except_field_types: %w[phone payment stamp])
    end

    it 'displays only the email step when only email is required' do
      visit start_form_path(slug: template.slug)

      expect(page).to have_content('Sei stato invitato a inviare un modulo')
      expect(page).to have_content("Invitato da #{account.name}")
      expect(page).to have_field('Email', type: 'email', placeholder: 'Fornisci la tua email per iniziare')
      expect(page).not_to have_field('Telefono', type: 'tel')
      expect(page).not_to have_field('Nome', type: 'text')
      expect(page).to have_button('Inizia')
    end

    it 'displays name, email, and phone fields together when all are required' do
      template.update(preferences: { link_form_fields: %w[email name phone] })

      visit start_form_path(slug: template.slug)

      expect(page).to have_content('Sei stato invitato a inviare un modulo')
      expect(page).to have_content("Invitato da #{account.name}")
      expect(page).to have_field('Email', type: 'email', placeholder: 'Fornisci la tua email')
      expect(page).to have_field('Nome', type: 'text', placeholder: 'Fornisci il tuo nome')
      placeholder = 'Fornisci il tuo telefono in formato internazionale'
      expect(page).to have_field('Telefono', type: 'tel', placeholder:)
      expect(page).to have_button('Inizia')
    end

    it 'displays only the name step when only name is required' do
      template.update(preferences: { link_form_fields: %w[name] })

      visit start_form_path(slug: template.slug)

      expect(page).to have_content('Sei stato invitato a inviare un modulo')
      expect(page).to have_content("Invitato da #{account.name}")
      expect(page).to have_field('Nome', type: 'text', placeholder: 'Fornisci il tuo nome per iniziare')
      expect(page).not_to have_field('Telefono', type: 'tel')
      expect(page).not_to have_field('Email', type: 'email')
      expect(page).to have_button('Inizia')
    end

    it 'displays only the phone step when only phone is required' do
      template.update(preferences: { link_form_fields: %w[phone] })

      visit start_form_path(slug: template.slug)

      expect(page).to have_content('Sei stato invitato a inviare un modulo')
      expect(page).to have_content("Invitato da #{account.name}")
      placeholder = 'Fornisci il tuo telefono in formato internazionale per iniziare'
      expect(page).to have_field('Telefono', type: 'tel', placeholder:)
      expect(page).not_to have_field('Nome', type: 'text')
      expect(page).not_to have_field('Email', type: 'email')
      expect(page).to have_button('Inizia')
    end

    it 'prevents starting the form if phone is not in international format' do
      template.update(preferences: { link_form_fields: %w[phone] })

      visit start_form_path(slug: template.slug)

      fill_in 'Telefono', with: '12345'

      expect { click_button 'Inizia' }.not_to(change { current_path })
    end

    it 'prevents starting the form if email is invali' do
      visit start_form_path(slug: template.slug)

      fill_in 'Email', with: 'invalid-email'

      expect { click_button 'Inizia' }.not_to(change { current_path })
    end

    it 'completes the form' do
      visit start_form_path(slug: template.slug)

      # Submit's email step
      fill_in 'Email', with: 'john.dou@example.com'
      click_button 'Inizia'
      click_button 'Compila e firma'

      # Text step
      fill_in 'First Name', with: 'John'
      click_button 'Avanti'

      # Date step
      fill_in 'Birthday', with: I18n.l(20.years.ago, format: '%Y-%m-%d')
      click_button 'Avanti'

      # Checkbox step
      check 'Do you agree?'
      click_button 'Avanti'

      # Radio step
      choose 'Boy'
      click_button 'Avanti'

      # Signature step
      draw_canvas
      click_button 'Avanti'

      # Number step
      fill_in 'House number', with: '123'
      click_button 'Avanti'

      # Multiple choice step
      %w[Red Blue].each { |color| check color }
      click_button 'Avanti'

      # Select step
      select 'Male', from: 'Gender'
      click_button 'Avanti'

      # Initials step
      draw_canvas
      click_button 'Avanti'

      # Image step
      find('#dropzone').click
      find('input[type="file"]', visible: false).attach_file(Rails.root.join('spec/fixtures/sample-image.png'))
      click_button 'Avanti'

      # File step
      find('#dropzone').click
      find('input[type="file"]', visible: false).attach_file(Rails.root.join('spec/fixtures/sample-document.pdf'))
      click_button 'Avanti'

      # Cell step
      fill_in 'Cell code', with: '123'
      find('#submit_form_button').click

      expect(page).to have_button('Scarica la tua copia')
      expect(page).to have_content('Documento firmato')

      submitter = template.submissions.last.submitters.last

      expect(submitter.email).to eq('john.dou@example.com')
      expect(submitter.ip).to eq('127.0.0.1')
      expect(submitter.ua).to be_present
      expect(submitter.opened_at).to be_present
      expect(submitter.completed_at).to be_present
      expect(submitter.declined_at).to be_nil

      expect(field_value(submitter, 'First Name')).to eq 'John'
      expect(field_value(submitter, 'Birthday')).to eq 20.years.ago.strftime('%Y-%m-%d')
      expect(field_value(submitter, 'Do you agree?')).to be_truthy
      expect(field_value(submitter, 'First child')).to eq 'Boy'
      expect(field_value(submitter, 'Signature')).to be_present
      expect(field_value(submitter, 'House number')).to eq 123
      expect(field_value(submitter, 'Colors')).to contain_exactly('Red', 'Blue')
      expect(field_value(submitter, 'Gender')).to eq 'Male'
      expect(field_value(submitter, 'Initials')).to be_present
      expect(field_value(submitter, 'Avatar')).to be_present
      expect(field_value(submitter, 'Attachment')).to be_present
      expect(field_value(submitter, 'Cell code')).to eq '123'
    end

    it 'completes the form when name, email, and phone are required' do
      template.update(preferences: { link_form_fields: %w[email name phone] })

      visit start_form_path(slug: template.slug)

      # Submit's name, email, and phone step
      fill_in 'Email', with: 'john.dou@example.com'
      fill_in 'Nome', with: 'John Doe'
      fill_in 'Telefono', with: '+17732298825'
      click_button 'Inizia'
      click_button 'Compila e firma'

      # Text step
      fill_in 'First Name', with: 'John'
      click_button 'Avanti'

      # Date step
      fill_in 'Birthday', with: I18n.l(20.years.ago, format: '%Y-%m-%d')
      click_button 'Avanti'

      # Checkbox step
      check 'Do you agree?'
      click_button 'Avanti'

      # Radio step
      choose 'Boy'
      click_button 'Avanti'

      # Signature step
      draw_canvas
      click_button 'Avanti'

      # Number step
      fill_in 'House number', with: '123'
      click_button 'Avanti'

      # Multiple choice step
      %w[Red Blue].each { |color| check color }
      click_button 'Avanti'

      # Select step
      select 'Male', from: 'Gender'
      click_button 'Avanti'

      # Initials step
      draw_canvas
      click_button 'Avanti'

      # Image step
      find('#dropzone').click
      find('input[type="file"]', visible: false).attach_file(Rails.root.join('spec/fixtures/sample-image.png'))
      click_button 'Avanti'

      # File step
      find('#dropzone').click
      find('input[type="file"]', visible: false).attach_file(Rails.root.join('spec/fixtures/sample-document.pdf'))
      click_button 'Avanti'

      # Cell step
      fill_in 'Cell code', with: '123'
      find('#submit_form_button').click

      expect(page).to have_button('Scarica la tua copia')
      expect(page).to have_content('Documento firmato')

      submitter = template.submissions.last.submitters.last

      expect(submitter.email).to eq('john.dou@example.com')
      expect(submitter.name).to eq('John Doe')
      expect(submitter.phone).to eq('+17732298825')
      expect(submitter.ip).to eq('127.0.0.1')
      expect(submitter.ua).to be_present
      expect(submitter.opened_at).to be_present
      expect(submitter.completed_at).to be_present
      expect(submitter.declined_at).to be_nil

      expect(field_value(submitter, 'First Name')).to eq 'John'
      expect(field_value(submitter, 'Birthday')).to eq 20.years.ago.strftime('%Y-%m-%d')
      expect(field_value(submitter, 'Do you agree?')).to be_truthy
      expect(field_value(submitter, 'First child')).to eq 'Boy'
      expect(field_value(submitter, 'Signature')).to be_present
      expect(field_value(submitter, 'House number')).to eq 123
      expect(field_value(submitter, 'Colors')).to contain_exactly('Red', 'Blue')
      expect(field_value(submitter, 'Gender')).to eq 'Male'
      expect(field_value(submitter, 'Initials')).to be_present
      expect(field_value(submitter, 'Avatar')).to be_present
      expect(field_value(submitter, 'Attachment')).to be_present
      expect(field_value(submitter, 'Cell code')).to eq '123'
    end

    it 'completes the form when identity verification with a 2FA code is enabled', sidekiq: :inline do
      create(:encrypted_config, key: EncryptedConfig::ESIGN_CERTS_KEY,
                                value: GenerateCertificate.call.transform_values(&:to_pem))

      template.update(preferences: { link_form_fields: %w[email name], shared_link_2fa: true })

      visit start_form_path(slug: template.slug)

      fill_in 'Email', with: 'john.dou@example.com'
      fill_in 'Nome', with: 'John Doe'

      expect do
        click_button 'Inizia'
      end.to change { ActionMailer::Base.deliveries.count }.by(1)

      email = ActionMailer::Base.deliveries.last
      code = email.body.encoded[%r{<b>(.*?)</b>}, 1]

      fill_in 'one_time_code', with: code

      click_button 'Invia'
      click_button 'Compila e firma'

      fill_in 'First Name', with: 'John'
      click_button 'Avanti'

      fill_in 'Birthday', with: I18n.l(20.years.ago, format: '%Y-%m-%d')
      click_button 'Avanti'

      check 'Do you agree?'
      click_button 'Avanti'

      choose 'Boy'
      click_button 'Avanti'

      draw_canvas
      click_button 'Avanti'

      fill_in 'House number', with: '123'
      click_button 'Avanti'

      %w[Red Blue].each { |color| check color }
      click_button 'Avanti'

      select 'Male', from: 'Gender'
      click_button 'Avanti'

      draw_canvas
      click_button 'Avanti'

      find('#dropzone').click
      find('input[type="file"]', visible: false).attach_file(Rails.root.join('spec/fixtures/sample-image.png'))
      click_button 'Avanti'

      find('#dropzone').click
      find('input[type="file"]', visible: false).attach_file(Rails.root.join('spec/fixtures/sample-document.pdf'))
      click_button 'Avanti'

      fill_in 'Cell code', with: '123'
      find('#submit_form_button').click

      expect(page).to have_button('Scarica la tua copia')
      expect(page).to have_content('Documento firmato')

      submitter = template.submissions.last.submitters.last

      expect(submitter.email).to eq('john.dou@example.com')
      expect(submitter.name).to eq('John Doe')
      expect(submitter.ip).to eq('127.0.0.1')
      expect(submitter.ua).to be_present
      expect(submitter.opened_at).to be_present
      expect(submitter.completed_at).to be_present
      expect(submitter.declined_at).to be_nil

      expect(field_value(submitter, 'First Name')).to eq 'John'
      expect(field_value(submitter, 'Birthday')).to eq 20.years.ago.strftime('%Y-%m-%d')
      expect(field_value(submitter, 'Do you agree?')).to be_truthy
      expect(field_value(submitter, 'First child')).to eq 'Boy'
      expect(field_value(submitter, 'Signature')).to be_present
      expect(field_value(submitter, 'House number')).to eq 123
      expect(field_value(submitter, 'Colors')).to contain_exactly('Red', 'Blue')
      expect(field_value(submitter, 'Gender')).to eq 'Male'
      expect(field_value(submitter, 'Initials')).to be_present
      expect(field_value(submitter, 'Avatar')).to be_present
      expect(field_value(submitter, 'Attachment')).to be_present
      expect(field_value(submitter, 'Cell code')).to eq '123'
    end
  end

  context 'when the submitter form link is opened' do
    let(:template) { create(:template, account:, author:, except_field_types: %w[phone payment stamp]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:, email: 'robin@example.com')
    end

    before do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'
    end

    it 'complete the form' do
      # Text step
      fill_in 'First Name', with: 'John'
      click_button 'Avanti'

      # Date step
      fill_in 'Birthday', with: I18n.l(20.years.ago, format: '%Y-%m-%d')
      click_button 'Avanti'

      # Checkbox step
      check 'Do you agree?'
      click_button 'Avanti'

      # Radio step
      choose 'Boy'
      click_button 'Avanti'

      # Signature step
      draw_canvas
      click_button 'Avanti'

      # Number step
      fill_in 'House number', with: '123'
      click_button 'Avanti'

      # Multiple choice step
      %w[Red Blue].each { |color| check color }
      click_button 'Avanti'

      # Select step
      select 'Male', from: 'Gender'
      click_button 'Avanti'

      # Initials step
      draw_canvas
      click_button 'Avanti'

      # Image step
      find('#dropzone').click
      find('input[type="file"]', visible: false).attach_file(Rails.root.join('spec/fixtures/sample-image.png'))
      click_button 'Avanti'

      # File step
      find('#dropzone').click
      find('input[type="file"]', visible: false).attach_file(Rails.root.join('spec/fixtures/sample-document.pdf'))
      click_button 'Avanti'

      # Cell step
      fill_in 'Cell code', with: '123'
      find('#submit_form_button').click

      expect(page).to have_button('Scarica la tua copia')
      expect(page).to have_content('Documento firmato')

      submitter.reload

      expect(submitter.email).to eq 'robin@example.com'
      expect(submitter.ip).to eq('127.0.0.1')
      expect(submitter.ua).to be_present
      expect(submitter.opened_at).to be_present
      expect(submitter.completed_at).to be_present
      expect(submitter.declined_at).to be_nil

      expect(field_value(submitter, 'First Name')).to eq 'John'
      expect(field_value(submitter, 'Birthday')).to eq 20.years.ago.strftime('%Y-%m-%d')
      expect(field_value(submitter, 'Do you agree?')).to be_truthy
      expect(field_value(submitter, 'First child')).to eq 'Boy'
      expect(field_value(submitter, 'Signature')).to be_present
      expect(field_value(submitter, 'House number')).to eq 123
      expect(field_value(submitter, 'Colors')).to contain_exactly('Red', 'Blue')
      expect(field_value(submitter, 'Gender')).to eq 'Male'
      expect(field_value(submitter, 'Initials')).to be_present
      expect(field_value(submitter, 'Avatar')).to be_present
      expect(field_value(submitter, 'Attachment')).to be_present
      expect(field_value(submitter, 'Cell code')).to eq '123'
    end
  end

  context 'when the text step' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[text]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    it 'completes the form if the field is filled' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      input = find_field('First Name')

      expect(input[:required]).to be_truthy
      expect(input[:placeholder]).to eq 'Scrivi qui'

      fill_in 'First Name', with: 'Mary'
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'First Name')).to eq 'Mary'
    end

    it 'keeps the field on one line and saves its text' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      input = find_field('First Name')

      expect(input.tag_name).to eq('input')

      expect(page).to have_no_css('.toggle-multiline-text-button')

      fill_in 'First Name', with: 'Very long text'
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(field_value(submitter, 'First Name')).to eq 'Very long text'
      expect(submitter.completed_at).to be_present
    end
  end

  context 'when the date step' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[date]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    it 'completes the form if the field is filled' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      input = find_field('Birthday')

      expect(input[:required]).to be_truthy

      fill_in 'Birthday', with: I18n.l(25.years.ago, format: '%Y-%m-%d')
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Birthday')).to eq 25.years.ago.strftime('%Y-%m-%d')
    end

    it 'requires the user to enter a date explicitly' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      input = find_field('Birthday')

      expect(input[:value]).to eq ''

      expect(page).to have_no_css('.set-current-date-button')
      find('#submit_form_button').click
      expect(page).to have_text('Compila tutti i campi per continuare.')
      expect(submitter.reload.completed_at).to be_nil

      fill_in 'Birthday', with: Time.zone.today.strftime('%Y-%m-%d')

      input = find_field('Birthday')

      expect(input[:value]).to eq Time.zone.now.strftime('%Y-%m-%d')

      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Birthday')).to eq Time.zone.now.strftime('%Y-%m-%d')
    end
  end

  context 'when the checkbox step' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[checkbox]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    it 'completes the form if the checkbox is checked' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      check 'Do you agree?'
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Do you agree?')).to be true
    end
  end

  context 'when the radio step' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[radio]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    it 'completes the form if the checkbox is checked' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      %w[Girl Boy].map { |v| find_field(v) }.each { |input| expect(input[:required]).to be_truthy }

      choose 'Boy'
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'First child')).to eq 'Boy'
    end
  end

  context 'when the signature step' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[signature]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    it 'completes the form if the canvas is drawn' do
      visit submit_form_path(slug: submitter.slug)

      click_button 'Compila e firma'
      draw_canvas
      click_button 'Firma e invia'

      expect(page).to have_content('Documento firmato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Signature')).to be_present
    end

    it 'shows an error message if the canvas is not drawn or too simple' do
      visit submit_form_path(slug: submitter.slug)

      click_button 'Compila e firma'
      page.find('canvas').click([], { x: 150, y: 100 })

      click_button 'Firma e invia'

      expect(page).to have_css('[role="alert"]', text: "La firma è troppo piccola. Rifalla un po' più grande.")
      expect(submitter.reload.completed_at).to be_nil
    end

    it 'completes the form if the canvas is typed' do
      visit submit_form_path(slug: submitter.slug)

      click_button 'Compila e firma'
      click_button 'Scrivi'
      fill_in 'signature_text_input', with: 'John Doe'
      click_button 'Firma e invia'

      expect(page).to have_content('Documento firmato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Signature')).to be_present
    end
  end

  context 'when the signature step with signing reason' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[signature]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    before do
      create(:account_config, account:, key: AccountConfig::REQUIRE_SIGNING_REASON_KEY, value: true)
    end

    it 'completes the form with signing reason selected' do
      visit submit_form_path(slug: submitter.slug)

      click_button 'Compila e firma'
      draw_canvas
      select 'Approvato'
      click_button 'Firma e invia'

      expect(page).to have_content('Documento firmato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Signature')).to be_present
    end
  end

  context 'when the number step' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[number]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    it 'completes the form if the field is filled' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      input = find_field('House number')

      expect(input[:required]).to be_truthy
      expect(input[:placeholder]).to eq 'Scrivi qui'

      fill_in 'House number', with: '4'
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'House number')).to eq 4
    end
  end

  context 'when the multiple choice step' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[multiple]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    it 'completes the form if the multiple choice is checked' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      %w[Red Green].each { |color| check color }
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Colors')).to contain_exactly('Red', 'Green')
    end
  end

  context 'when the select step' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[select]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    it 'completes the form if the multiple choice is checked' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      select 'Female', from: 'Gender'

      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Gender')).to eq 'Female'
    end
  end

  context 'when the initials step' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[initials]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    it 'completes the form if the canvas is typed' do
      visit submit_form_path(slug: submitter.slug)

      click_button 'Compila e firma'
      fill_in 'initials_text_input', with: 'John Doe'
      find('#submit_form_button').click

      expect(page).to have_content('Documento firmato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Initials')).to be_present
    end

    it 'completes the form if the canvas is drawn' do
      visit submit_form_path(slug: submitter.slug)

      click_button 'Compila e firma'
      click_button 'A mano'
      draw_canvas
      find('#submit_form_button').click

      expect(page).to have_content('Documento firmato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Initials')).to be_present
    end

    it 'offers drawn or typed initials without photo upload' do
      visit submit_form_path(slug: submitter.slug)

      click_button 'Compila e firma'
      expect(page).to have_no_css('.upload-image-button')
      fill_in 'initials_text_input', with: 'John Doe'

      find('#submit_form_button').click

      expect(page).to have_content('Documento firmato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Initials')).to be_present
    end
  end

  context 'when the image step' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[image]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    it 'completes the form if the image is uploaded' do
      visit submit_form_path(slug: submitter.slug)

      click_button 'Compila e firma'
      find('#dropzone').click
      find('input[type="file"]', visible: false).attach_file(Rails.root.join('spec/fixtures/sample-image.png'))
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Avatar')).to be_present
    end
  end

  context 'when the file step' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[file]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    it 'completes the form if the file is uploaded' do
      visit submit_form_path(slug: submitter.slug)

      click_button 'Compila e firma'
      find('#dropzone').click
      find('input[type="file"]', visible: false).attach_file(Rails.root.join('spec/fixtures/sample-document.pdf'))
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Attachment')).to be_present
    end
  end

  context 'when the cells step' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[cells]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    it 'completes the form if the field is filled' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      input = find_field('Cell code')

      expect(input[:required]).to be_truthy
      expect(input[:placeholder]).to eq 'Scrivi qui'

      fill_in 'Cell code', with: '456'
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Cell code')).to eq '456'
    end
  end

  context 'when the field with conditions' do
    let(:template) { create(:template, account:, author:, only_field_types: ['text']) }
    let(:submission) { create(:submission, :with_submitters, template:) }
    let(:template_attachment) { template.schema.first }
    let(:template_submitter) { submission.template_submitters.first }
    let(:submitter) { submission.submitters.first }
    let(:fields) do
      [
        {
          'uuid' => 'da7e0d56-fdb0-441a-bbed-d0f6f2e10fd6',
          'submitter_uuid' => submitter.uuid,
          'name' => 'Full Name',
          'type' => 'text',
          'required' => false,
          'preferences' => {},
          'conditions' => [],
          'areas' => [
            {
              'x' => 0.1117351575121163,
              'y' => 0.08950650415231329,
              'w' => 0.2,
              'h' => 0.02857142857142857,
              'attachment_uuid' => template_attachment['attachment_uuid'],
              'page' => 0
            }
          ]
        },
        {
          'uuid' => 'd32ad52a-8f6b-4e32-b0d6-6258fb47440b',
          'submitter_uuid' => submitter.uuid,
          'name' => 'Email',
          'type' => 'text',
          'required' => false,
          'preferences' => {},
          'conditions' => [],
          'validation' => { 'pattern' => '^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$' },
          'areas' => [
            {
              'x' => 0.1097914983844911,
              'y' => 0.1417641720258019,
              'w' => 0.2,
              'h' => 0.02857142857142857,
              'attachment_uuid' => template_attachment['attachment_uuid'],
              'page' => 0
            }
          ]
        },
        {
          'uuid' => 'c6e013ae-f9f6-4b3a-ad33-b7e772a0a49f',
          'submitter_uuid' => submitter.uuid,
          'name' => 'Phone',
          'type' => 'text',
          'required' => false,
          'preferences' => {},
          'areas' => [
            {
              'x' => 0.1100060581583199,
              'y' => 0.2553160344676159,
              'w' => 0.2,
              'h' => 0.02857142857142857,
              'attachment_uuid' => template_attachment['attachment_uuid'],
              'page' => 0
            }
          ]
        },
        {
          'uuid' => '64523936-22fd-41f8-b997-ede8fbe467cc',
          'submitter_uuid' => submitter.uuid,
          'name' => 'Comment',
          'type' => 'text',
          'required' => false,
          'preferences' => {},
          'conditions' => [
            { 'field_uuid' => 'da7e0d56-fdb0-441a-bbed-d0f6f2e10fd6', 'action' => 'not_empty' },
            { 'field_uuid' => 'd32ad52a-8f6b-4e32-b0d6-6258fb47440b', 'action' => 'not_empty' },
            { 'field_uuid' => 'c6e013ae-f9f6-4b3a-ad33-b7e772a0a49f', 'action' => 'not_empty', 'operation' => 'or' }
          ],
          'areas' => [
            {
              'x' => 0.1145875403877221,
              'y' => 0.1982961365432846,
              'w' => 0.2,
              'h' => 0.02857142857142857,
              'attachment_uuid' => template_attachment['attachment_uuid'],
              'page' => 0
            }
          ]
        }
      ]
    end

    before do
      template.update(fields:)
      submission.update(template_fields: fields)
    end

    it 'completes the form and saves the conditional field when all required fields are filled' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'
      fill_in 'Full Name (facoltativo)', with: 'John Doe'
      click_button 'Avanti'

      fill_in 'Email (facoltativo)', with: 'john.due@example.com'
      click_button 'Avanti'

      fill_in 'Phone (facoltativo)', with: '+1 (773) 229-8825'
      click_button 'Avanti'

      fill_in 'Comment', with: 'This is a comment'
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Full Name')).to eq 'John Doe'
      expect(field_value(submitter, 'Email')).to eq 'john.due@example.com'
      expect(field_value(submitter, 'Phone')).to eq '+1 (773) 229-8825'
      expect(field_value(submitter, 'Comment')).to eq 'This is a comment'
    end

    it 'completes the form and saves the conditional field when minimum required fields are filled' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'
      fill_in 'Full Name (facoltativo)', with: 'John Doe'
      click_button 'Avanti'

      fill_in 'Email (facoltativo)', with: 'john.due@example.com'
      click_button 'Avanti'

      fill_in 'Phone (facoltativo)', with: ''
      click_button 'Avanti'

      fill_in 'Comment', with: 'This is a comment'
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Full Name')).to eq 'John Doe'
      expect(field_value(submitter, 'Email')).to eq 'john.due@example.com'
      expect(field_value(submitter, 'Phone')).to be_empty
      expect(field_value(submitter, 'Comment')).to eq 'This is a comment'
    end

    it 'completes the form without saving the conditional field when not enough fields are filled' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      fill_in 'Full Name (facoltativo)', with: 'Jane Doe'
      click_button 'Avanti'

      fill_in 'Email (facoltativo)', with: ''
      click_button 'Avanti'

      fill_in 'Phone (facoltativo)', with: ''
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Full Name')).to eq 'Jane Doe'
      expect(field_value(submitter, 'Email')).to be_empty
      expect(field_value(submitter, 'Phone')).to be_empty
      expect(field_value(submitter, 'Comment')).to be_nil
    end

    it 'completes the form without saving the conditional field when only partial fields are filled' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      fill_in 'Full Name (facoltativo)', with: ''
      click_button 'Avanti'

      fill_in 'Email (facoltativo)', with: 'john.due@example.com'
      click_button 'Avanti'

      fill_in 'Phone (facoltativo)', with: '+1 (773) 229-8825'
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'Full Name')).to be_empty
      expect(field_value(submitter, 'Email')).to eq 'john.due@example.com'
      expect(field_value(submitter, 'Phone')).to eq '+1 (773) 229-8825'
      expect(field_value(submitter, 'Comment')).to be_nil
    end
  end

  context 'when the masked field' do
    let(:template) { create(:template, submitter_count: 2, account:, author:, only_field_types: %w[text]) }
    let(:submission) { create(:submission, template: template) }
    let!(:first_submitter) { create(:submitter, submission:, uuid: template.submitters[0]['uuid'], account:) }
    let!(:second_submitter) { create(:submitter, submission:, uuid: template.submitters[1]['uuid'], account:) }

    it 'shows the masked value instead of the real value' do
      field = submission.template_fields.find do |f|
        f['name'] == 'First Name' && f['submitter_uuid'] == first_submitter.uuid
      end
      field['preferences']['mask'] = true
      submission.save!

      visit submit_form_path(slug: first_submitter.slug)
      click_button 'Compila e firma'

      fill_in 'First Name', with: 'Jahn'
      find('#submit_form_button').click

      visit submit_form_path(slug: second_submitter.slug)

      expect(page).to have_content('XXXX')
    end
  end

  context 'when the template requires multiple submitters' do
    let(:template) do
      create(:template, shared_link: true, submitter_count: 2, account:, author:, only_field_types: %w[text])
    end

    context 'when default signer details are not defined' do
      it 'shows an explanation error message if a logged-in user associated with the template account opens the link' do
        sign_in author
        visit start_form_path(slug: template.slug)
        fill_in 'Email', with: author.email
        click_button 'Inizia'

        expect(page).to have_content('Questa sottomissione ha più firmatari')
        expect(page).to have_link('guida', href: 'https://www.docuseal.com/resources/pre-filling-recipients')
      end

      it 'shows a "Not found" error message if a logged-out user associated with the template account opens the link' do
        visit start_form_path(slug: template.slug)
        fill_in 'Email', with: author.email
        click_button 'Inizia'

        expect(page).to have_content('Non trovato')
      end

      it 'shows a "Not found" error message if an unrelated user opens the link' do
        visit start_form_path(slug: template.slug)
        fill_in 'Email', with: 'john.doe@example.com'
        click_button 'Inizia'

        expect(page).to have_content('Non trovato')
      end
    end
  end

  context 'when the template shared link is disabled' do
    let(:template) do
      create(:template, shared_link: false, account:, author:, only_field_types: %w[text])
    end

    context 'when user is logged in' do
      before do
        login_as author
        visit start_form_path(slug: template.slug)
      end

      it 'shows a warning that the shared link is disabled and provides an option to enable it' do
        expect(page).to have_content('Il link condiviso è attualmente disabilitato')
        expect(page).to have_content(template.name)
        expect(page).to have_button('Abilita link condiviso')
      end

      it 'enables the shared link' do
        expect do
          click_button 'Abilita link condiviso'
        end.to change { template.reload.shared_link }.from(false).to(true)

        expect(page).to have_content('Sei stato invitato a inviare un modulo')
      end
    end
  end

  context 'when a form is completed' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[text signature]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) { create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:) }

    before do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'
    end

    it 'sends completed email' do
      fill_in 'First Name', with: 'Adam'
      click_on 'Avanti'
      draw_canvas

      click_on 'Firma e invia'

      expect(page).to have_content('Documento firmato')
      expect(ProcessSubmitterCompletionJob.jobs.size).to eq(1)
    end
  end

  context 'when decline is enabled' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[text]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) { create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:) }

    it 'declines the form and shows the declined page' do
      visit submit_form_path(slug: submitter.slug)

      find('#decline_button').click
      fill_in 'reason', with: 'I do not agree with the terms'
      within('dialog[open]') { click_button 'Rifiuta' }

      expect(page).to have_content('Hai rifiutato questo documento')

      submitter.reload

      expect(submitter.declined_at).to be_present
    end
  end

  context 'when delegate is enabled' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[text]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) { create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:) }

    before do
      create(:account_config, account:, key: AccountConfig::ALLOW_TO_DELEGATE_KEY, value: true)
    end

    it 'delegates the form to another email and shows the delegated page' do
      visit submit_form_path(slug: submitter.slug)

      find('#delegate_button').click
      fill_in 'email', with: 'delegate@example.com'
      within('dialog[open]') { click_button 'Delega' }

      expect(page).to have_content('Il documento è stato delegato')

      submitter.reload

      expect(submitter.email).to eq('delegate@example.com')
    end
  end

  context 'when the 2FA email verification is enabled', sidekiq: :inline do
    let(:template) { create(:template, account:, author:, only_field_types: %w[text]) }
    let(:submission) { create(:submission, template:) }
    let(:submitter) do
      create(:submitter, submission:, uuid: template.submitters.first['uuid'], account:)
    end

    before do
      template.update(preferences: { require_email_2fa: true })
      create(:encrypted_config, key: EncryptedConfig::ESIGN_CERTS_KEY,
                                value: GenerateCertificate.call.transform_values(&:to_pem))
    end

    it 'completes the form if the one-time password is filled correctly' do
      visit submit_form_path(slug: submitter.slug)

      click_button 'Inviami il codice'

      email = ActionMailer::Base.deliveries.last
      body = Nokogiri::HTML(email.html_part&.body&.decoded || email.body.decoded)
      one_time_code = body.at_css('td[bgcolor="#fff5df"]').text.strip

      fill_in 'one_time_code', with: one_time_code

      click_button 'Apri il documento'
      click_button 'Compila e firma'

      fill_in 'First Name', with: 'Mary'
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'First Name')).to eq 'Mary'
    end

    it "doesn't complete the form if the one-time code is invalid" do
      visit submit_form_path(slug: submitter.slug)

      click_button 'Inviami il codice'
      fill_in 'one_time_code', with: '123456'
      click_button 'Apri il documento'

      expect(page).to have_content 'Il codice non è corretto. Controllalo e riprova.'
    end

    it 'completes the form after resending the one time code' do
      visit submit_form_path(slug: submitter.slug)

      click_button 'Inviami il codice'

      find('#resend_label').click
      expect(page).to have_text('Hai appena chiesto un codice.')
      submitter.submission_events.where(event_type: 'send_2fa_email').update_all(created_at: 16.seconds.ago)
      find('#resend_label').click
      expect(page).to have_text('Ti abbiamo inviato un nuovo codice.')

      email = ActionMailer::Base.deliveries.last
      body = Nokogiri::HTML(email.html_part&.body&.decoded || email.body.decoded)
      one_time_code = body.at_css('td[bgcolor="#fff5df"]').text.strip

      fill_in 'one_time_code', with: one_time_code

      click_button 'Apri il documento'
      click_button 'Compila e firma'

      fill_in 'First Name', with: 'Mary'
      find('#submit_form_button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'First Name')).to eq 'Mary'
    end
  end

  context 'when header complete button' do
    let(:template) { create(:template, account:, author:, only_field_types: %w[text date]) }
    let(:submission) { create(:submission, :with_submitters, template:) }
    let(:submitter) { submission.submitters.first }

    before do
      template.fields.second['required'] = false
      template.save!
      submission.update(template_fields: template.fields)
    end

    it 'opens the document for reading and lets the signer choose a field or the first incomplete step' do
      visit submit_form_path(slug: submitter.slug)

      expect(page).to have_text('Leggi il documento, poi compila i campi.')
      expect(page).to have_button('Compila e firma')
      expect(page).to have_no_css('#form_container')

      all('.field-area.cursor-pointer', count: 2).last.click
      expect(page).to have_field('Birthday')
      find('#minimize_form_button').click
      expect(page).to have_no_css('#form_container')

      click_button 'Compila e firma'
      expect(page).to have_field('First Name')
    end

    it 'offers to continue after saving a field and when reopening the document' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'
      fill_in 'First Name', with: 'John Doe'
      click_button 'Avanti'
      expect(page).to have_field('Birthday')

      find('#minimize_form_button').click
      expect(page).to have_text('Mancano ancora dei campi.')
      expect(page).to have_button('Continua')

      visit submit_form_path(slug: submitter.slug)
      expect(page).to have_no_css('#form_container')
      click_button 'Continua'
      expect(page).to have_field('Birthday')
    end

    it 'shows the header completion action only after required fields and hides partial download' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      expect(page).to have_button('Rifiuta')
      expect(page).to have_no_css('#signing_form_header download-button')
      expect(page).not_to have_css('#complete_button_container button')

      fill_in 'First Name', with: 'John Doe'
      click_button 'Avanti'

      expect(page).to have_css('#complete_button_container button')
      expect(page).to have_button('Rifiuta')
      expect(page).to have_no_css('#signing_form_header download-button')
    end

    it 'completes the form via header complete button skipping optional fields' do
      visit submit_form_path(slug: submitter.slug)
      click_button 'Compila e firma'

      fill_in 'First Name', with: 'John Doe'
      click_button 'Avanti'

      find('#complete_button_container button').click

      expect(page).to have_content('Documento completato')

      submitter.reload

      expect(submitter.completed_at).to be_present
      expect(field_value(submitter, 'First Name')).to eq 'John Doe'
    end
  end

  context 'when a view-only party opens the form' do
    let(:template) { create(:template, account:, author:, submitter_count: 2, only_field_types: %w[text]) }
    let(:viewer_uuid) { template.submitters.second['uuid'] }
    let(:submission) do
      create(:submission, template:).tap do |s|
        s.update!(
          template_fields: s.template_fields.reject { |f| f['submitter_uuid'] == viewer_uuid },
          template_submitters: s.template_submitters.map do |ts|
            ts['uuid'] == viewer_uuid ? ts.merge('is_viewer' => true) : ts
          end
        )
      end
    end
    let(:viewer) { create(:submitter, submission:, uuid: viewer_uuid, account:, email: 'viewer@example.com') }

    it 'opens the document form read-only for a view-only party' do
      visit submit_form_path(slug: viewer.slug)

      expect(page).to have_content(template.name)
      expect(page).to have_no_css('#form_container')
    end
  end
end
