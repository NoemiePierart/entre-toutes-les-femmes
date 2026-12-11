require "test_helper"

# Chrome 158 refuses the "*" origin Capybara 3.40 sends to clear storage between
# tests. The site keeps nothing in the browser but its session cookie, so
# clearing cookies is enough.
module ChromeStorageReset
  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageReset)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]
end
