require "test_helper"

class WwwRedirectTest < ActionDispatch::IntegrationTest
  test "www sends visitors to the main address, on the same page" do
    host! "www.entretouteslesfemmes.fr"

    get "/lettres?page=2"

    assert_response :moved_permanently
    assert_redirected_to "https://entretouteslesfemmes.fr/lettres?page=2"
  end

  test "the home page on www goes to the main home page" do
    host! "www.entretouteslesfemmes.fr"

    get "/"

    assert_redirected_to "https://entretouteslesfemmes.fr/"
  end

  test "the main address is served normally" do
    host! "entretouteslesfemmes.fr"

    get "/"

    assert_response :success
  end
end
