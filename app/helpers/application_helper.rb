module ApplicationHelper
  # Shows a mentor's round avatar picture.
  # Village mentors use the drawings in app/assets/images/avatars.
  # A character without a picture yet shows a circle with their first letter.
  # Example: <%= mentor_avatar(@mentor, "avatar-lg") %>
  def mentor_avatar(mentor, size_class = "avatar-md")
    if mentor.avatar.present?
      image_tag("avatars/#{mentor.avatar}", alt: mentor.name, class: "mentor-avatar #{size_class}")
    else
      content_tag(:div, mentor.name.first.upcase, class: "mentor-avatar mentor-avatar-letter #{size_class}",
                                                  title: mentor.name)
    end
  end
end
