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

  test "there is no password reset by e-mail" do
    User.create!(email: "admin@example.com", password: "password123", admin: true)

    get "/users/password/new"
    assert_response :not_found

    assert_no_emails do
      post "/users/password", params: { user: { email: "admin@example.com" } }
    end
    assert_response :not_found
  end

  test "the sign-in page offers neither sign-up nor password reset" do
    get new_user_session_path

    assert_response :success
    assert_no_match "Créer un compte", response.body
    assert_no_match "Mot de passe oublié", response.body
  end

  test "a wrong password is refused in French" do
    post user_session_path, params: { user: { email: "personne@example.com", password: "faux" } }

    assert_match "Adresse e-mail ou mot de passe incorrect.", response.body
  end

  test "a password changed in the console sends no e-mail" do
    admin = User.create!(email: "admin@example.com", password: "password123", admin: true)

    assert_no_emails do
      admin.update!(password: "un-nouveau-mot-de-passe", password_confirmation: "un-nouveau-mot-de-passe")
    end
  end
end
