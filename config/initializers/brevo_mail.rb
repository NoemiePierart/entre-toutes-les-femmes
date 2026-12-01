# Makes `delivery_method = :brevo` available (see lib/brevo_mail_delivery.rb).
# to_prepare, so the class is looked up again after a code reload in development.
Rails.application.config.to_prepare do
  ActionMailer::Base.add_delivery_method :brevo, BrevoMailDelivery
end
