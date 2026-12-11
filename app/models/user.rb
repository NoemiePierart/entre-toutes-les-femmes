class User < ApplicationRecord
  # Sign-in only: no sign-up, no account page, no password reset by e-mail.
  # The admin's e-mail and password are changed in the console.
  devise :database_authenticatable, :rememberable, :validatable

  has_many :posts, dependent: :destroy
end
