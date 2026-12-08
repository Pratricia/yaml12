///|
test "parse flat mapping" {
  let entries = @yaml12.parse("name: yaml12\nversion: 0.1.0\n")
  assert_eq(entries.length(), 2)
  let (key0, value0) = entries[0]
  assert_eq(key0, "name")
  match value0 {
    Scalar(text) => assert_eq(text, "yaml12")
  }
}

///|
test "skip comments and blank lines" {
  let entries = @yaml12.parse("# a comment\n\na: 1\n\n# another\nb: 2\n")
  assert_eq(entries.length(), 2)
  assert_eq(entries[0].0, "a")
  assert_eq(entries[1].0, "b")
}

///|
test "trim spaces around key and value" {
  let entries = @yaml12.parse("  key  :   value with spaces  \n")
  assert_eq(entries.length(), 1)
  let (key, value) = entries[0]
  assert_eq(key, "key")
  match value {
    Scalar(text) => assert_eq(text, "value with spaces")
  }
}

///|
test "reject line without colon" {
  let failed = try {
    let _ = @yaml12.parse("this is not a mapping")
    false
  } catch {
    _ => true
  }
  assert_true(failed)
}
