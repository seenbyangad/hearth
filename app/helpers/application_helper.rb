module ApplicationHelper
  # Shows a mentor's round avatar picture (the images are in app/assets/images/avatars).
  # Example: <%= mentor_avatar(@mentor, "avatar-lg") %>
  def mentor_avatar(mentor, size_class = "avatar-md")
    image_tag("avatars/#{mentor.avatar}", alt: mentor.name, class: "mentor-avatar #{size_class}")
  end
end
