///|
test "whitebox: indent counts spaces only" {
  assert_eq(indent_of("    key: 1"), 4)
  assert_eq(indent_of("\tkey: 1"), 0)
  assert_eq(indent_of("key: 1"), 0)
}

///|
test "whitebox: comments respect quotes" {
  assert_eq(strip_comment("a: 1 # note").trim(), "a: 1")
  assert_eq(strip_comment("url: http://x#y"), "url: http://x#y")
  assert_eq(strip_comment("b: 'x # y'"), "b: 'x # y'")
}

///|
test "whitebox: key colon detection" {
  assert_eq(find_key_colon("key: value"), 3)
  assert_eq(find_key_colon("http://example.com"), -1)
  assert_eq(find_key_colon("plain"), -1)
}

///|
test "whitebox: unquote handles both quote styles" {
  assert_eq(unquote("'it''s'"), "it's")
  assert_eq(unquote("\"a\\nb\""), "a\nb")
  assert_eq(unquote("plain"), "plain")
}

///|
test "whitebox: trailing newline trimming" {
  assert_eq(trim_trailing_newlines("a\n\n"), "a")
  assert_eq(trim_trailing_newlines("a\r\n"), "a")
  assert_eq(trim_trailing_newlines("a"), "a")
}

///|
test "whitebox: strip indent" {
  assert_eq(strip_indent("    x", 2), "  x")
  assert_eq(strip_indent("  x", 9), "x")
}

///|
test "whitebox: split anchor and tag" {
  let (name, rest) = split_anchor("&a rest")
  assert_eq(name, "a")
  assert_eq(rest, "rest")
  let (tag, body) = split_tag("!!str 1")
  assert_eq(tag, "!!str")
  assert_eq(body, "1")
}
