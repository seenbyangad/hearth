module ApplicationHelper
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
