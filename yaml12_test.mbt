///|
fn mapping_of(
  value : @yaml12.YamlValue,
) -> Array[(String, @yaml12.YamlValue)] raise {
  match value {
    Mapping(entries) => entries
    _ => fail("expected mapping")
  }
}

///|
fn sequence_of(value : @yaml12.YamlValue) -> Array[@yaml12.YamlValue] raise {
  match value {
    Sequence(items) => items
    _ => fail("expected sequence")
  }
}

///|
fn field(
  entries : Array[(String, @yaml12.YamlValue)],
  key : String,
) -> @yaml12.YamlValue raise {
  for entry in entries {
    let (k, v) = entry
    if k == key {
      return v
    }
  }
  fail("missing key: " + key)
}

///|
test "parse flat mapping" {
  let entries = mapping_of(@yaml12.parse("name: yaml12\nversion: 0.1.0\n"))
  assert_eq(entries.length(), 2)
  match field(entries, "name") {
    Scalar(text) => assert_eq(text, "yaml12")
    _ => fail("expected scalar")
  }
}

///|
test "skip comments and blank lines" {
  let entries = mapping_of(
    @yaml12.parse("# a comment\n\na: 1\n\n# another\nb: 2\n"),
  )
  assert_eq(entries.length(), 2)
  match field(entries, "a") {
    Scalar(text) => assert_eq(text, "1")
    _ => fail("expected scalar")
  }
}

///|
test "trim spaces around key and value" {
  let entries = mapping_of(@yaml12.parse("  key  :   value with spaces  \n"))
  match field(entries, "key") {
    Scalar(text) => assert_eq(text, "value with spaces")
    _ => fail("expected scalar")
  }
}

///|
test "nested mapping and sequence" {
  let text = "name: yaml12\nmeta:\n  version: 1\n  tags:\n    - yaml\n    - parser\n"
  let root = mapping_of(@yaml12.parse(text))
  let meta = mapping_of(field(root, "meta"))
  assert_eq(meta.length(), 2)
  let tags = sequence_of(field(meta, "tags"))
  assert_eq(tags.length(), 2)
}

///|
test "sequence of mappings" {
  let text = "items:\n  - name: a\n    value: 1\n  - name: b\n    value: 2\n"
  let root = mapping_of(@yaml12.parse(text))
  let items = sequence_of(field(root, "items"))
  assert_eq(items.length(), 2)
  let first = mapping_of(items[0])
  match field(first, "name") {
    Scalar(text) => assert_eq(text, "a")
    _ => fail("expected scalar")
  }
}

///|
test "flow collections" {
  let text = "flow: {a: 1, b: [x, y]}\n"
  let root = mapping_of(@yaml12.parse(text))
  let flow = mapping_of(field(root, "flow"))
  assert_eq(flow.length(), 2)
  let b = sequence_of(field(flow, "b"))
  assert_eq(b.length(), 2)
}

///|
test "quoted scalars" {
  let text = "single: 'it''s ok'\ndouble: \"line\\nbreak\"\n"
  let root = mapping_of(@yaml12.parse(text))
  match field(root, "single") {
    Scalar(text) => assert_eq(text, "it's ok")
    _ => fail("expected scalar")
  }
  match field(root, "double") {
    Scalar(text) => assert_eq(text, "line\nbreak")
    _ => fail("expected scalar")
  }
}

///|
test "anchor and alias" {
  let text = "base: &b\n  x: 1\ncopy: *b\n"
  let root = mapping_of(@yaml12.parse(text))
  let copy = mapping_of(field(root, "copy"))
  assert_eq(copy.length(), 1)
}

///|
test "tag" {
  let text = "value: !!str 123\n"
  let root = mapping_of(@yaml12.parse(text))
  match field(root, "value") {
    Tagged(tag, inner) => {
      assert_eq(tag, "!!str")
      match inner {
        Scalar(text) => assert_eq(text, "123")
        _ => fail("expected scalar")
      }
    }
    _ => fail("expected tagged value")
  }
}

///|
test "multi document" {
  let docs = @yaml12.parse_all("---\na: 1\n---\nb: 2\n")
  assert_eq(docs.length(), 2)
}

///|
test "json output" {
  let json = @yaml12.to_json(@yaml12.parse("a: 1\n"))
  assert_eq(json, "{\"a\":\"1\"}")
}

///|
test "merge key with explicit override" {
  let text = "defaults: &d\n  a: 1\n  b: 2\nitem:\n  <<: *d\n  b: 3\n"
  let root = mapping_of(@yaml12.parse(text))
  let item = mapping_of(field(root, "item"))
  match field(item, "a") {
    Scalar(text) => assert_eq(text, "1")
    _ => fail("expected scalar")
  }
  match field(item, "b") {
    Scalar(text) => assert_eq(text, "3")
    _ => fail("expected scalar")
  }
}

///|
test "literal block scalar" {
  let root = mapping_of(@yaml12.parse("script: |\n  line one\n  line two\n"))
  match field(root, "script") {
    Scalar(text) => assert_eq(text, "line one\nline two\n")
    _ => fail("expected scalar")
  }
}

///|
test "folded block scalar" {
  let root = mapping_of(@yaml12.parse("text: >\n  hello\n  world\n"))
  match field(root, "text") {
    Scalar(text) => assert_eq(text, "hello world\n")
    _ => fail("expected scalar")
  }
}

///|
test "strip chomping" {
  let root = mapping_of(@yaml12.parse("text: |-\n  a\n  b\n"))
  match field(root, "text") {
    Scalar(text) => assert_eq(text, "a\nb")
    _ => fail("expected scalar")
  }
}

///|
test "bare scalar document" {
  match @yaml12.parse("hello") {
    Scalar(text) => assert_eq(text, "hello")
    _ => fail("expected scalar document")
  }
}

///|
test "json escapes quotes and backslashes" {
  let json = @yaml12.to_json(@yaml12.parse("a: 'x\"y'\nb: 'c\\d'\n"))
  assert_eq(json, "{\"a\":\"x\\\"y\",\"b\":\"c\\\\d\"}")
}

///|
test "yaml round-trip preserves nested mapping" {
  let text = "a:\n  b: 1\n  c:\n    - x\n    - y\n"
  let original = @yaml12.to_json(@yaml12.parse(text))
  let emitted = @yaml12.to_yaml(@yaml12.parse(text))
  let again = @yaml12.to_json(@yaml12.parse(emitted))
  assert_eq(again, original)
}

///|
test "nested flow collections" {
  let root = mapping_of(@yaml12.parse("v: [{a: 1}, {b: [2, 3]}]\n"))
  let items = sequence_of(field(root, "v"))
  assert_eq(items.length(), 2)
  let first = mapping_of(items[0])
  match field(first, "a") {
    Scalar(text) => assert_eq(text, "1")
    _ => fail("expected scalar")
  }
}

///|
test "tag with flow mapping" {
  let root = mapping_of(@yaml12.parse("v: !!map {a: 1}\n"))
  match field(root, "v") {
    Tagged(tag, inner) => {
      assert_eq(tag, "!!map")
      let mapping = mapping_of(inner)
      match field(mapping, "a") {
        Scalar(text) => assert_eq(text, "1")
        _ => fail("expected scalar")
      }
    }
    _ => fail("expected tagged value")
  }
}

///|
test "anchor on sequence" {
  let root = mapping_of(@yaml12.parse("base: &b\n  - 1\n  - 2\ncopy: *b\n"))
  let copy = sequence_of(field(root, "copy"))
  assert_eq(copy.length(), 2)
}

///|
test "multi document second document" {
  let docs = @yaml12.parse_all("---\na: 1\n---\nb: 2\n")
  let second = mapping_of(docs[1])
  match field(second, "b") {
    Scalar(text) => assert_eq(text, "2")
    _ => fail("expected scalar")
  }
}

///|
test "crlf input has no carriage returns" {
  let root = mapping_of(
    @yaml12.parse("script: |\r\n  line one\r\n  line two\r\n"),
  )
  match field(root, "script") {
    Scalar(text) => assert_eq(text, "line one\nline two\n")
    _ => fail("expected scalar")
  }
}

///|
test "anchors on sequence items" {
  let root = mapping_of(
    @yaml12.parse("items:\n  - &a one\n  - &b two\n  - *a\n  - *b\n"),
  )
  let items = sequence_of(field(root, "items"))
  assert_eq(items.length(), 4)
  match items[2] {
    Scalar(text) => assert_eq(text, "one")
    _ => fail("expected scalar")
  }
}

///|
test "tag followed by anchor" {
  let root = mapping_of(
    @yaml12.parse("anchored: !local &anchor value\nalias: *anchor\n"),
  )
  match field(root, "alias") {
    Tagged(tag, inner) => {
      assert_eq(tag, "!local")
      match inner {
        Scalar(text) => assert_eq(text, "value")
        _ => fail("expected scalar")
      }
    }
    _ => fail("expected tagged value")
  }
}

///|
test "document level block scalar" {
  match @yaml12.parse(">\n folded\n line\n") {
    Scalar(text) => assert_eq(text, "folded line\n")
    _ => fail("expected scalar document")
  }
}

///|
test "document marker with inline content" {
  let root = mapping_of(@yaml12.parse("--- a: 1\n"))
  match field(root, "a") {
    Scalar(text) => assert_eq(text, "1")
    _ => fail("expected scalar")
  }
}
