require "test_helper"

class UsersAccessTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "public sign-up is closed" do
    get "/users/sign_up"
    assert_response :not_found
  end

  test "there is no account page to change the e-mail or password, even signed in" do
    sign_in User.create!(email: "admin@example.com", password: "password123", admin: true)

    get "/users/edit"
    assert_response :not_found

    patch "/users", params: { user: { password: "un-autre-mot-de-passe", current_password: "password123" } }
    assert_response :not_found
  end

  test "the sign-in page no longer offers to create an account" do
    get new_user_session_path

    assert_response :success
    assert_no_match "Créer un compte", response.body
  end

  test "a forgotten password sends a reset e-mail in French, from the site's address" do
    User.create!(email: "admin@example.com", password: "password123", admin: true)

    assert_emails 1 do
      post user_password_path, params: { user: { email: "admin@example.com" } }
    end

    mail = ActionMailer::Base.deliveries.last
    assert_equal [ "bonjour@entretouteslesfemmes.fr" ], mail.from
    assert_equal "Changer votre mot de passe", mail.subject
    assert_match "Choisir un nouveau mot de passe", mail.body.to_s
  end

  test "a wrong password is refused in French" do
    post user_session_path, params: { user: { email: "personne@example.com", password: "faux" } }

    assert_match "Adresse e-mail ou mot de passe incorrect.", response.body
  end

  test "the forgotten-password form gives the same answer for an unknown address" do
    User.create!(email: "admin@example.com", password: "password123", admin: true)

    post user_password_path, params: { user: { email: "admin@example.com" } }
    known = flash[:notice]
    post user_password_path, params: { user: { email: "inconnue@example.com" } }

    assert_redirected_to new_user_session_path
    assert_equal known, flash[:notice]
    assert_match "Si cette adresse est connue", known
  end

  test "the admin is warned by e-mail when her password changes" do
    admin = User.create!(email: "admin@example.com", password: "password123", admin: true)

    assert_emails 1 do
      admin.update!(password: "un-nouveau-mot-de-passe", password_confirmation: "un-nouveau-mot-de-passe")
    end
    assert_equal "Votre mot de passe a été modifié", ActionMailer::Base.deliveries.last.subject
  end
end
