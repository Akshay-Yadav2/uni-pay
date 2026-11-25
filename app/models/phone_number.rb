# Turns what a student types into the E.164 form Twilio needs. US numbers only:
# a Twilio trial can only text numbers in its own country anyway.
module PhoneNumber
  def self.normalize(input)
    digits = input.to_s.gsub(/\D/, "")
    digits = digits.delete_prefix("1") if digits.length == 11
    return nil unless digits.match?(/\A[2-9]\d{9}\z/)

    "+1#{digits}"
  end
end
