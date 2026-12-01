module Users
  class PasswordsController < Devise::PasswordsController
    # Keeps anyone from flooding the admin's mailbox (and the Brevo quota) with reset e-mails
    rate_limit to: 5, within: 15.minutes, only: :create, with: -> {
      redirect_to new_user_password_path, alert: "Trop de demandes. Réessayez dans quelques minutes."
    }
  end
end
