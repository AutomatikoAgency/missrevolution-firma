# frozen_string_literal: true

class SendSubmissionEmailController < ApplicationController
  layout 'form'
  around_action :with_browser_locale

  skip_before_action :authenticate_user!
  skip_before_action :verify_authenticity_token
  skip_authorization_check

  SEND_DURATION = 30.minutes

  def create
    if params[:template_slug]
      template = Template.find_by!(slug: params[:template_slug])

      @submitter =
        Submitter.completed.where(template_id: template.id).find_by(email: params[:email].to_s.downcase)
    elsif params[:submission_slug]
      submission = Submission.find_by!(slug: params[:submission_slug])

      @submitter = submission.submitters.order(:completed_at).find_by(email: params[:email].to_s.downcase)

      unless @submitter
        flash[:copy_email] = params[:email].to_s
        return redirect_to submissions_preview_completed_path(params[:submission_slug], status: :error)
      end
    else
      @submitter = Submitter.find_by!(slug: params[:submitter_slug])
    end

    if @submitter && completed_submitter?(@submitter)
      RateLimit.call("send-email-#{@submitter.id}", limit: 2, ttl: 5.minutes)

      unless @submitter.account.archived_at?
        @recent_copy = recently_sent?(@submitter)
        @copy_requested = !@recent_copy

        SubmitterMailer.documents_copy_email(@submitter, sig: true).deliver_later! if @copy_requested
      end
    end

    respond_to do |f|
      f.html { render :success }
      f.json { head :ok }
    end
  end

  private

  def completed_submitter?(submitter)
    submitter.completed_at? || (submitter.viewer? && submitter.submission.completed_at?)
  end

  def recently_sent?(submitter)
    EmailEvent.exists?(tag: :submitter_documents_copy, email: submitter.email, emailable: submitter,
                                       event_type: :send, created_at: SEND_DURATION.ago..Time.current)
  end
end
