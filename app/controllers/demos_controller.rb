class DemosController < ApplicationController
  COOLDOWN_SECONDS = 15

  helper_method :cooldown_seconds_left
  DEMOS = [
    { id: "accordion", title: "Accordion" },
    { id: "character-count", title: "Character Count" },
    { id: "checkbox-required", title: "Checkbox Required" },
    { id: "clipboard", title: "Clipboard" },
    { id: "cooldown", title: "Cooldown" },
    { id: "datetime-local", title: "Datetime Local" },
    { id: "dependent-select", title: "Dependent Select" },
    { id: "direct-upload-progress", title: "Direct Upload Progress" },
    { id: "dismiss", title: "Dismiss" },
    { id: "file-preview", title: "File Preview" },
    { id: "form-confirm", title: "Form Confirm" },
    { id: "match-validator", title: "Match Validator" },
    { id: "number-format", title: "Number Format" },
    { id: "password-reveal", title: "Password Reveal" },
    { id: "password-rules", title: "Password Rules" },
    { id: "relative-time", title: "Relative Time" },
    { id: "responsive-disable", title: "Responsive Disable" },
    { id: "row-select", title: "Row Select" },
    { id: "search-filter", title: "Search Filter" },
    { id: "slug", title: "Slug" },
    { id: "table-sort", title: "Table Sort" },
    { id: "tabs", title: "Tabs" },
    { id: "unsaved-changes", title: "Unsaved Changes" }
  ].freeze

  def index
    @demos = DEMOS
  end

  def show
    @demos = DEMOS
    @demo = DEMOS.find { |demo| demo[:id] == params[:id] }
    raise ActionController::RoutingError, "Not Found" unless @demo

    render @demo[:id]
  end

  # Stands in for "resend the verification code": records when it was sent in
  # the session (no database), so a reload still renders the time left.
  def cooldown_resend
    if cooldown_seconds_left.zero?
      session[:cooldown_sent_at] = Time.current.to_f
      session[:cooldown_sends] = session[:cooldown_sends].to_i + 1
    end
    redirect_to demo_path("cooldown"), status: :see_other
  end

  # Stands in for a Rails save: counts it in the session and redirects back,
  # so Turbo's redirect visit is what unsaved-changes must not prompt on.
  def unsaved_changes_save
    session[:unsaved_changes_saves] = session[:unsaved_changes_saves].to_i + 1
    redirect_to demo_path("unsaved-changes"), status: :see_other
  end

  private

  def cooldown_seconds_left
    sent_at = session[:cooldown_sent_at]
    return 0 unless sent_at

    [ (sent_at + COOLDOWN_SECONDS - Time.current.to_f).ceil, 0 ].max
  end
end
