# Delivers the site's e-mails (password reset) through Brevo's transactional
# API, with the API key the site already has: no SMTP account to manage.
# Registered as the :brevo delivery method in config/initializers/brevo_mail.rb.
class BrevoMailDelivery
  attr_accessor :settings

  def initialize(settings = {})
    @settings = settings
  end

  def deliver!(mail)
    client = settings[:client] || BrevoClient.new
    client.send_email(self.class.payload(mail))
  end

  def self.payload(mail)
    sender = mail[:from].addrs.first
    html = part_body(mail, "text/html")
    text = part_body(mail, "text/plain")

    {
      sender: { email: sender.address, name: sender.display_name }.compact,
      to: mail.to.map { |address| { email: address } },
      replyTo: mail.reply_to&.first&.then { |address| { email: address } },
      subject: mail.subject,
      htmlContent: html,
      textContent: text
    }.compact
  end

  def self.part_body(mail, mime_type)
    if mail.multipart?
      mail.all_parts.find { |part| part.mime_type == mime_type }&.decoded
    elsif mail.mime_type == mime_type || (mail.mime_type.nil? && mime_type == "text/plain")
      mail.decoded
    end
  end
end
