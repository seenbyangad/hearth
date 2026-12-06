require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "format_message shows **bold** and *italics*" do
    assert_equal "<em>ruffles feathers</em> You did <strong>great</strong>!",
                 format_message("*ruffles feathers* You did **great**!")
  end

  test "format_message leaves single stars alone, like in maths or a list" do
    assert_equal "2 * 3 = 6", format_message("2 * 3 = 6")
    assert_equal "* eggs\n* rice", format_message("* eggs\n* rice")
  end

  test "format_message never lets HTML run, even inside bold or italics" do
    result = format_message("**<script>alert(1)</script>** *<img src=x onerror=alert(1)>*")

    assert_not_includes result, "<script>"
    assert_not_includes result, "<img"
    assert_includes result, "<strong>&lt;script&gt;alert(1)&lt;/script&gt;</strong>"
  end
end
