require "application_system_test_case"

class AdminPublishingTest < ApplicationSystemTestCase
  setup do
    User.create!(email: "admin@example.com", password: "password123", admin: true)
    Theme.find_or_create_by!(name: "Du grain à moudre")
    Newsletter.create!(number: 60, published_on: Date.new(2026, 12, 6))
  end

  test "the admin signs in, writes an article and finds it published" do
    visit new_user_session_path
    fill_in "Adresse e-mail", with: "admin@example.com"
    fill_in "Mot de passe", with: "password123"
    click_on "Se connecter"

    click_on "Nouvel article"
    fill_in "Titre", with: "Le silence de l'Avent"
    select "Lettre 60 — 6 décembre 2026", from: "Lettre"
    select "Du grain à moudre", from: "Thème"
    find("trix-editor").click.set("Attendre, c'est déjà recevoir.")
    click_on "Publier l'article"

    assert_text "Article publié."
    assert_selector "h1", text: "Le silence de l'Avent"
    assert_text "Attendre, c'est déjà recevoir."
  end

  test "the admin reaches the account page to change the password" do
    visit new_user_session_path
    fill_in "Adresse e-mail", with: "admin@example.com"
    fill_in "Mot de passe", with: "password123"
    click_on "Se connecter"

    click_on "Mon compte"

    assert_selector "h2", text: "Modifier mon compte"
  end
end
