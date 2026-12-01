require "test_helper"

class BrevoMailDeliveryTest < ActiveSupport::TestCase
  class FakeClient
    attr_reader :sent

    def send_email(payload)
      @sent = payload
    end
  end

  test "sends the e-mail to Brevo with its sender, recipient, subject and body" do
    mail = Mail.new do
      from "Entre toutes les femmes <bonjour@entretouteslesfemmes.fr>"
      to "lectrice@example.com"
      subject "Changer votre mot de passe"
      content_type "text/html; charset=UTF-8"
      body "<p>Bonjour,</p>"
    end
    client = FakeClient.new

    BrevoMailDelivery.new(client: client).deliver!(mail)

    assert_equal({ email: "bonjour@entretouteslesfemmes.fr", name: "Entre toutes les femmes" }, client.sent[:sender])
    assert_equal [ { email: "lectrice@example.com" } ], client.sent[:to]
    assert_equal "Changer votre mot de passe", client.sent[:subject]
    assert_equal "<p>Bonjour,</p>", client.sent[:htmlContent]
    assert_nil client.sent[:textContent]
  end

  test "keeps both versions of a multipart e-mail" do
    mail = Mail.new do
      from "bonjour@entretouteslesfemmes.fr"
      to "lectrice@example.com"
      subject "Essai"
      text_part { body "Bonjour" }
      html_part { content_type "text/html; charset=UTF-8"; body "<p>Bonjour</p>" }
    end

    payload = BrevoMailDelivery.payload(mail)

    assert_equal "Bonjour", payload[:textContent]
    assert_equal "<p>Bonjour</p>", payload[:htmlContent]
    assert_equal({ email: "bonjour@entretouteslesfemmes.fr" }, payload[:sender])
  end
end
