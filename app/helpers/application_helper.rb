module ApplicationHelper
  # Shows a chat message with **bold** and *italics* (characters use italics for small actions, like *waves*).
  # Everything else stays plain text: the HTML is escaped FIRST, so nothing anyone types can run as code.
  # Example: format_message("*smiles* That's **great**!") gives "<em>smiles</em> That's <strong>great</strong>!"
  def format_message(text)
    safe_text = ERB::Util.html_escape(text.to_s).to_str

    formatted = safe_text
                .gsub(/\*\*(.+?)\*\*/, '<strong>\1</strong>')     # **bold**
                .gsub(/\*(\S(?:[^*]*?\S)?)\*/, '<em>\1</em>')     # *italics* (but not "2 * 3" or "* a list")

    formatted.html_safe # safe: everything the user or the AI wrote was escaped above
  end

  # Shows a mentor's round avatar picture.
  # - Village mentors use the drawings in app/assets/images/avatars.
  # - Characters use the picture Hearth drew for them.
  # - A character without a picture (yet) shows their first letter in a circle. It pulses while Hearth is drawing.
  # Example: <%= mentor_avatar(@mentor, "avatar-lg") %>
  def mentor_avatar(mentor, size_class = "avatar-md")
    if mentor.photo.attached?
      # rails_blob_path (not url) so the picture also works in live updates
      image_tag(rails_blob_path(mentor.photo, only_path: true), alt: mentor.name, class: "mentor-avatar #{size_class}")
    elsif mentor.avatar.present?
      image_tag("avatars/#{mentor.avatar}", alt: mentor.name, class: "mentor-avatar #{size_class}")
    else
      drawing_class = mentor.drawing? ? "mentor-avatar-drawing" : ""
      # grapheme_clusters.first (not just .first) keeps an emoji like 👩🏽‍🍳 in one piece
      content_tag(:div, mentor.name.grapheme_clusters.first.to_s.upcase,
                  class: "mentor-avatar mentor-avatar-letter #{drawing_class} #{size_class}", title: mentor.name)
    end
  end
end
