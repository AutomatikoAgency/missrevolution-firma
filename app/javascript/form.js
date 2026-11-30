import './native'

import { createApp, reactive } from 'vue'

import Form from './submission_form/form'
import mrI18n from './missrevolution/i18n_it'
import DownloadButton from './elements/download_button'
import ToggleSubmit from './elements/toggle_submit'
import FetchForm from './elements/fetch_form'
import ScrollButtons from './elements/scroll_buttons'
import PageContainer from './elements/page_container'
import SubmitForm from './elements/submit_form'
import ModalButton from './elements/modal_button'
import NativeAction from './elements/native_action'

if (document.documentElement.dataset.theme === 'missrevolution') {
  const feedback = new WeakMap()

  document.addEventListener('invalid', (event) => {
    const field = event.target
    const code = field.id === 'one_time_code'
    if (!field.validity.valueMissing && !field.validity.typeMismatch && !(code && field.validity.patternMismatch)) return

    const email = field.type === 'email'
    const declineReason = field.matches('form[action$="/decline"] textarea[name="reason"]')
    const hintText = code
      ? 'Scrivi il codice di 6 cifre che hai ricevuto per email.'
      : declineReason ? 'Scrivi il motivo per continuare.' : email ? 'Scrivi il tuo indirizzo email.' : null
    const message = hintText || 'Compila questo campo per continuare.'
    field.setCustomValidity(message)
    field.setAttribute('aria-invalid', 'true')

    if (!feedback.has(field)) {
      const hint = document.createElement('p')
      hint.className = 'mr-errore-campo'
      hint.id = `mr-obbligatorio-${field.id || field.name}`
      hint.setAttribute('role', 'alert')
      hint.textContent = hintText || 'Compila tutti i campi per continuare.'
      const attributes = field.getAttribute('aria-describedby')
      field.setAttribute('aria-describedby', [attributes, hint.id].filter(Boolean).join(' '))
      if (field.form?.id === 'steps_form') {
        document.getElementById('submit_form_button').after(hint)
      } else {
        field.after(hint)
      }
      feedback.set(field, { hint, attributes })
    }
  }, true)

  document.addEventListener('input', (event) => {
    const field = event.target
    const error = feedback.get(field)
    if (!error) return

    field.setCustomValidity('')
    field.removeAttribute('aria-invalid')
    if (error.attributes) {
      field.setAttribute('aria-describedby', error.attributes)
    } else {
      field.removeAttribute('aria-describedby')
    }
    error.hint.remove()
    feedback.delete(field)
  })
}

const safeRegisterElement = (name, element, options = {}) => !window.customElements.get(name) && window.customElements.define(name, element, options)

safeRegisterElement('download-button', DownloadButton)
safeRegisterElement('toggle-submit', ToggleSubmit)
safeRegisterElement('fetch-form', FetchForm)
safeRegisterElement('scroll-buttons', ScrollButtons)
safeRegisterElement('page-container', PageContainer)
safeRegisterElement('submit-form', SubmitForm)
safeRegisterElement('modal-button', ModalButton)
safeRegisterElement('native-action', NativeAction)
safeRegisterElement('submission-form', class extends HTMLElement {
  connectedCallback () {
    this.appElem = document.createElement('div')

    const branded = document.documentElement.dataset.theme === 'missrevolution'
    const completedMessage = JSON.parse(this.dataset.completedMessage || '{}')

    this.app = createApp(Form, {
      submitter: JSON.parse(this.dataset.submitter),
      inviteSubmitters: JSON.parse(this.dataset.inviteSubmitters),
      optionalInviteSubmitters: JSON.parse(this.dataset.optionalInviteSubmitters),
      schema: JSON.parse(this.dataset.schema),
      canSendEmail: this.dataset.canSendEmail === 'true',
      prefillSignature: this.dataset.prefillSignature ? JSON.parse(this.dataset.prefillSignature) : null,
      prefillInitials: this.dataset.prefillInitials ? JSON.parse(this.dataset.prefillInitials) : null,
      currentUser: this.dataset.currentUser ? JSON.parse(this.dataset.currentUser) : null,
      readBeforeSign: branded && Boolean(this.closest('[data-mr-read-first="true"]')),
      goToLast: this.dataset.goToLast === 'true',
      isDemo: this.dataset.isDemo === 'true',
      attribution: this.dataset.attribution !== 'false',
      scrollPadding: this.dataset.scrollPadding || '-80px',
      signatureText: this.dataset.signatureText,
      language: this.dataset.language,
      paymentProvider: this.dataset.paymentProvider,
      dryRun: this.dataset.dryRun === 'true',
      viewToken: this.dataset.viewToken,
      expand: ['true', 'false'].includes(this.dataset.expand) ? this.dataset.expand === 'true' : null,
      withSignatureId: this.dataset.withSignatureId === 'true',
      requireSigningReason: this.dataset.requireSigningReason === 'true',
      withConfetti: this.dataset.withConfetti === 'true',
      nativePlatform: this.dataset.nativePlatform,
      withFieldLabels: this.dataset.withFieldLabels !== 'false',
      withDisclosure: this.dataset.withDisclosure === 'true',
      reuseSignature: this.dataset.reuseSignature !== 'false',
      withTypedSignature: this.dataset.withTypedSignature !== 'false',
      authenticityToken: document.querySelector('meta[name="csrf-token"]')?.content,
      rememberSignature: this.dataset.rememberSignature === 'true',
      values: reactive(JSON.parse(this.dataset.values)),
      completedButton: JSON.parse(this.dataset.completedButton || '{}'),
      withQrButton: !branded,
      withSendCopyButton: !branded,
      i18n: branded ? mrI18n : {},
      completedMessage: branded ? { body: mrI18n.mr_completato_testo, ...completedMessage } : completedMessage,
      completedRedirectUrl: this.dataset.completedRedirectUrl,
      attachments: reactive(JSON.parse(this.dataset.attachments)),
      fields: JSON.parse(this.dataset.fields),
      completeButtonContainer: document.getElementById('complete_button_container'),
      completeButtonScrollContainer: document.getElementById('complete_button_container_scroll')
    })

    this.app.mount(this.appElem)

    this.appendChild(this.appElem)
  }

  disconnectedCallback () {
    this.app?.unmount()
    this.appElem?.remove()
  }
})
