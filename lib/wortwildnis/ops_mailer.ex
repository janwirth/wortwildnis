defmodule Wortwildnis.OpsMailer do
  @moduledoc """
  Wortwildnis's ops mails, sent by the shared `OpsMail` (projects/shared/release_mail in the
  infrastructure repo): a boot mail after each start in prod (after `make deploy` with the
  changelog). The first production error mails immediately; the rest in a 10 minute
  window go out as one digest. Best effort: a mail failure never crashes the app.
  """

  @config [
    otp_app: :wortwildnis,
    app: "Wortwildnis",
    from: {"Wortwildnis", "info@wortwildnis.de"},
    to: "kontakt@jan-wirth.de",
    mailer: Wortwildnis.Mailer,
    error_digest_ms: :timer.minutes(10)
  ]

  def notify_boot, do: OpsMail.notify_boot(@config)
  def attach_error_handler, do: OpsMail.attach_error_handler(@config)
end
