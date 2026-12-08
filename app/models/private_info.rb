# Hides phone numbers and email addresses in what a child types, BEFORE it's saved or sent to the AI (version 6).
# Children don't always know these are private. The friend also kindly reminds them (see app/models/kid_rules.rb).
#
# Example:
#   PrivateInfo.hide("call me on 07700 900123 or mia@example.com") # => "call me on ••• or •••"
class PrivateInfo
  EMAIL = /[\w.+-]+@[\w-]+(\.[\w-]+)+/
  # 7 or more digits, maybe with spaces, dashes, dots or brackets between them (like "07700 900 123")
  PHONE = /\+?\d(?:[\s\-.()]*\d){6,}/

  def self.hide(text)
    text.to_s.gsub(EMAIL, "•••").gsub(PHONE, "•••")
  end
end
