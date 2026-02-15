defmodule Jutsu.Emails.AuthEmail do
  import Swoosh.Email

  @from_address {"Jutsu", "noreply@jutsu.app"}

  def email_verification(%{email: email}, token) do
    verification_url = "#{base_url()}/verify-email?token=#{token}"

    new()
    |> to(email)
    |> from(@from_address)
    |> subject("Verify your email address")
    |> text_body("""
    Verify your email address

    Click the link below to verify your email address:

    #{verification_url}

    This link will expire in 24 hours.

    If you did not create an account, you can ignore this email.
    """)
  end

  def email_addition_verification(email_address, token) do
    verification_url = "#{base_url()}/settings/emails/verify?token=#{token}"

    new()
    |> to(email_address)
    |> from(@from_address)
    |> subject("Verify your additional email address on Jutsu")
    |> text_body("""
    Verify your email address

    Click the link below to verify this email address:

    #{verification_url}

    This link will expire in 24 hours.

    If you did not add this email address, you can ignore this email.
    """)
  end

  def password_reset(%{email: email}, token) do
    reset_url = "#{base_url()}/reset-password?token=#{token}"

    new()
    |> to(email)
    |> from(@from_address)
    |> subject("Reset your password")
    |> text_body("""
    Reset your password

    Click the link below to reset your password:

    #{reset_url}

    This link will expire in 1 hour.

    If you did not request a password reset, you can ignore this email.
    """)
  end

  defp base_url do
    Application.get_env(:jutsu, :frontend_url, "http://localhost:3000")
  end
end
