///|
/// A YAML node.
pub enum YamlValue {
  Null
  Scalar(String)
  Sequence(Array[YamlValue])
  Mapping(Array[(String, YamlValue)])
  Tagged(String, YamlValue)
}

///|
/// One meaningful source line: indentation plus content without comments.
priv struct Line {
  indent : Int32
  text : String
  raw : String
}

///|
/// Recursive-descent parser state.
priv struct Parser {
  lines : Array[Line]
  mut pos : Int32
  anchors : Array[(String, YamlValue)]
}

///|
/// Public entry point: parse a YAML stream into documents.
pub fn parse_all(input : String) -> Array[YamlValue] raise {
  let lines = preprocess(input)
  let parser = { lines, pos: 0, anchors: [], }
  let docs : Array[YamlValue] = []
  while true {
    skip_blank(parser)
    if parser.pos >= parser.lines.length() {
      break
    }
    let line = parser.lines[parser.pos]
    if line.text == "---" || line.text == "..." {
      parser.pos = parser.pos + 1
      continue
    }
    if line.text.has_prefix("--- ") {
      parser.lines[parser.pos] = {
        indent: line.indent,
        text: line.text[4:].trim().to_owned(),
        raw: line.raw,
      }
    }
    docs.push(parse_node(parser, line.indent))
  }
  docs
}

///|
/// Parse a single-document YAML string.
pub fn parse(input : String) -> YamlValue raise {
  let docs = parse_all(input)
  if docs.length() == 0 {
    Null
  } else {
    docs[0]
  }
}

///|
/// Strip comments and blank lines, and record indentation.
fn preprocess(input : String) -> Array[Line] {
  let out : Array[Line] = []
  for raw in input.split("\n") {
    let raw_chars = raw.to_array()
    let raw_text = if raw_chars.length() > 0 &&
      raw_chars[raw_chars.length() - 1] == '\r' {
      slice(raw_chars, 0, raw_chars.length() - 1)
    } else {
      raw.to_owned()
    }
    let without_comment = strip_comment(raw_text)
    let text = without_comment.trim().to_owned()
    out.push({ indent: indent_of(raw_text), text, raw: raw_text, })
  }
  out
}

///|
/// Number of leading spaces. Tabs are not valid YAML indentation.
fn indent_of(line : String) -> Int32 {
  let chars = line.to_array()
  let mut i = 0
  let mut n = 0
  while i < chars.length() {
    if chars[i] == ' ' {
      n = n + 1
      i = i + 1
    } else {
      break
    }
  }
  n
}

///|
/// Remove a trailing comment, respecting single and double quotes.
fn strip_comment(line : String) -> String {
  let chars = line.to_array()
  let mut i = 0
  let mut quote = 0 // 0 none, 1 single, 2 double
  while i < chars.length() {
    let c = chars[i]
    if quote == 0 {
      if c == '\'' {
        quote = 1
      } else if c == '"' {
        quote = 2
      } else if c == '#' && (i == 0 || is_space(chars[i - 1])) {
        return slice(chars, 0, i)
      }
    } else if quote == 1 {
      if c == '\'' {
        quote = 0
      }
    } else if c == '\\' && i + 1 < chars.length() {
      i = i + 1
    } else if c == '"' {
      quote = 0
    }
    i = i + 1
  }
  line
}

///|
fn is_space(c : Char) -> Bool {
  c == ' ' || c == '\t'
}

///|
fn slice(chars : Array[Char], start : Int32, end : Int32) -> String {
  let out : Array[Char] = []
  let mut i = start
  while i < end && i < chars.length() {
    out.push(chars[i])
    i = i + 1
  }
  String::from_array(out)
}

///|
fn skip_blank(parser : Parser) -> Unit {
  while parser.pos < parser.lines.length() &&
        parser.lines[parser.pos].text.is_empty() {
    parser.pos = parser.pos + 1
  }
}

///|
fn parse_node(parser : Parser, indent : Int32) -> YamlValue raise {
  skip_blank(parser)
  if parser.pos >= parser.lines.length() {
    return Null
  }
  let line = parser.lines[parser.pos]
  if line.indent < indent {
    return Null
  }
  if line.text == "---" || line.text == "..." {
    return Null
  }
  if line.text.has_prefix("- ") || line.text == "-" {
    parse_sequence(parser, line.indent)
  } else if find_key_colon(line.text) >= 0 {
    parse_mapping(parser, line.indent)
  } else {
    parser.pos = parser.pos + 1
    parse_value(parser, line.text, line.indent)
  }
}

///|
fn parse_mapping(parser : Parser, indent : Int32) -> YamlValue raise {
  let entries : Array[(String, YamlValue)] = []
  while true {
    skip_blank(parser)
    if parser.pos >= parser.lines.length() {
      break
    }
    let line = parser.lines[parser.pos]
    if line.indent != indent {
      break
    }
    if line.text == "---" || line.text == "..." || line.text.has_prefix("- ") {
      break
    }
    let colon = find_key_colon(line.text)
    if colon < 0 {
      break
    }
    let key = unquote(line.text[0:colon].trim().to_owned())
    let rest = line.text[colon + 1:].trim().to_owned()
    parser.pos = parser.pos + 1
    let value = if rest.is_empty() {
      if parser.pos < parser.lines.length() &&
        parser.lines[parser.pos].indent > indent {
        parse_node(parser, parser.lines[parser.pos].indent)
      } else {
        Null
      }
    } else {
      parse_value(parser, rest, indent)
    }
    if key == "<<" {
      merge_into(entries, value)
    } else {
      set_entry(entries, key, value)
    }
  }
  Mapping(entries)
}

///|
fn parse_sequence(parser : Parser, indent : Int32) -> YamlValue raise {
  let items : Array[YamlValue] = []
  while true {
    skip_blank(parser)
    if parser.pos >= parser.lines.length() {
      break
    }
    let line = parser.lines[parser.pos]
    if line.indent != indent {
      break
    }
    if !(line.text.has_prefix("- ") || line.text == "-") {
      break
    }
    let rest = if line.text == "-" {
      ""
    } else {
      line.text[2:].trim().to_owned()
    }
    parser.pos = parser.pos + 1
    if rest.is_empty() {
      if parser.pos < parser.lines.length() &&
        parser.lines[parser.pos].indent > indent {
        items.push(parse_node(parser, parser.lines[parser.pos].indent))
      } else {
        items.push(Null)
      }
    } else if find_key_colon(rest) >= 0 &&
      !rest.has_prefix("[") &&
      !rest.has_prefix("{") &&
      !rest.has_prefix("&") &&
      !rest.has_prefix("!") &&
      !rest.has_prefix("*") &&
      !rest.has_prefix("|") &&
      !rest.has_prefix(">") {
      // "- key: value" starts an inline mapping; subsequent keys are indented by 2.
      items.push(parse_inline_mapping(parser, rest, indent + 2))
    } else {
      items.push(parse_value(parser, rest, indent))
    }
  }
  Sequence(items)
}

///|
/// Parse a mapping whose first entry is on the same line as a sequence dash.
fn parse_inline_mapping(
  parser : Parser,
  first : String,
  indent : Int32,
) -> YamlValue raise {
  let entries : Array[(String, YamlValue)] = []
  let colon = find_key_colon(first)
  let key = unquote(first[0:colon].trim().to_owned())
  let rest = first[colon + 1:].trim().to_owned()
  let first_value = if rest.is_empty() {
    if parser.pos < parser.lines.length() &&
      parser.lines[parser.pos].indent > indent {
      parse_node(parser, parser.lines[parser.pos].indent)
    } else {
      Null
    }
  } else {
    parse_value(parser, rest, indent)
  }
  entries.push((key, first_value))
  while parser.pos < parser.lines.length() {
    let line = parser.lines[parser.pos]
    if line.indent != indent {
      break
    }
    if line.text.has_prefix("- ") || line.text == "---" || line.text == "..." {
      break
    }
    let c = find_key_colon(line.text)
    if c < 0 {
      break
    }
    let k = unquote(line.text[0:c].trim().to_owned())
    let r = line.text[c + 1:].trim().to_owned()
    parser.pos = parser.pos + 1
    let v = if r.is_empty() {
      if parser.pos < parser.lines.length() &&
        parser.lines[parser.pos].indent > indent {
        parse_node(parser, parser.lines[parser.pos].indent)
      } else {
        Null
      }
    } else {
      parse_value(parser, r, indent)
    }
    set_entry(entries, k, v)
  }
  Mapping(entries)
}

///|
/// Parse a value that appears after `key:` or `- `.
fn parse_value(
  parser : Parser,
  text : String,
  indent : Int32,
) -> YamlValue raise {
  let trimmed = text.trim().to_owned()
  if trimmed.has_prefix("|") || trimmed.has_prefix(">") {
    return parse_block_scalar(parser, trimmed, indent)
  }
  if trimmed.has_prefix("&") {
    let (name, rest) = split_anchor(trimmed)
    let inner = if rest.has_prefix("!") {
      let (tag, after) = split_tag(rest)
      let node = if after.is_empty() {
        if parser.pos < parser.lines.length() &&
          parser.lines[parser.pos].indent > indent {
          parse_node(parser, parser.lines[parser.pos].indent)
        } else {
          Null
        }
      } else {
        parse_inline(parser, after)
      }
      Tagged(tag, node)
    } else if rest.is_empty() {
      if parser.pos < parser.lines.length() &&
        parser.lines[parser.pos].indent > indent {
        parse_node(parser, parser.lines[parser.pos].indent)
      } else {
        Null
      }
    } else {
      parse_inline(parser, rest)
    }
    parser.anchors.push((name, inner))
    inner
  } else if trimmed.has_prefix("!") {
    let (tag, rest) = split_tag(trimmed)
    if rest.has_prefix("&") {
      let (name, after) = split_anchor(rest)
      let value = if after.is_empty() {
        if parser.pos < parser.lines.length() &&
          parser.lines[parser.pos].indent > indent {
          parse_node(parser, parser.lines[parser.pos].indent)
        } else {
          Null
        }
      } else {
        parse_inline(parser, after)
      }
      let tagged = Tagged(tag, value)
      parser.anchors.push((name, tagged))
      tagged
    } else {
      let value = if rest.is_empty() {
        if parser.pos < parser.lines.length() &&
          parser.lines[parser.pos].indent > indent {
          parse_node(parser, parser.lines[parser.pos].indent)
        } else {
          Null
        }
      } else {
        parse_inline(parser, rest)
      }
      Tagged(tag, value)
    }
  } else {
    parse_inline(parser, trimmed)
  }
}

///|
fn parse_inline(parser : Parser, text : String) -> YamlValue raise {
  let s = text.trim().to_owned()
  if s.is_empty() {
    return Null
  }
  if s.has_prefix("*") {
    let name = s[1:].trim().to_owned()
    for entry in parser.anchors {
      let (key, value) = entry
      if key == name {
        return value
      }
    }
    raise Failure("unknown anchor: " + name)
  }
  if s.has_prefix("[") {
    let flow = { chars: s.to_array(), pos: 0, }
    let value = parse_flow_sequence(flow, parser)
    return value
  }
  if s.has_prefix("{") {
    let flow = { chars: s.to_array(), pos: 0, }
    let value = parse_flow_mapping(flow, parser)
    return value
  }
  if s.has_prefix("\"") || s.has_prefix("'") {
    return Scalar(parse_quoted(s))
  }
  Scalar(s)
}

///|
fn split_anchor(text : String) -> (String, String) {
  let chars = text.to_array()
  let mut i = 1
  while i < chars.length() && !is_space(chars[i]) {
    i = i + 1
  }
  let name = slice(chars, 1, i)
  let rest = slice(chars, i, chars.length()).trim().to_owned()
  (name, rest)
}

///|
fn split_tag(text : String) -> (String, String) {
  let chars = text.to_array()
  let mut i = 1
  while i < chars.length() && !is_space(chars[i]) {
    i = i + 1
  }
  let tag = slice(chars, 0, i)
  let rest = slice(chars, i, chars.length()).trim().to_owned()
  (tag, rest)
}

///|
fn unquote(text : String) -> String {
  if text.has_prefix("\"") || text.has_prefix("'") {
    parse_quoted(text)
  } else {
    text
  }
}

///|
fn parse_quoted(text : String) -> String {
  let chars = text.to_array()
  if chars.length() < 2 {
    return text
  }
  let quote = chars[0]
  let out : Array[Char] = []
  let mut i = 1
  while i + 1 < chars.length() {
    let c = chars[i]
    if quote == '\'' {
      if c == '\'' && i + 1 < chars.length() && chars[i + 1] == '\'' {
        out.push('\'')
        i = i + 2
      } else if c == '\'' {
        break
      } else {
        out.push(c)
        i = i + 1
      }
    } else if c == '\\' && i + 1 < chars.length() {
      let e = chars[i + 1]
      if e == 'n' {
        out.push('\n')
      } else if e == 't' {
        out.push('\t')
      } else if e == 'r' {
        out.push('\r')
      } else if e == '"' {
        out.push('"')
      } else if e == '\\' {
        out.push('\\')
      } else {
        out.push(e)
      }
      i = i + 2
    } else if c == '"' {
      break
    } else {
      out.push(c)
      i = i + 1
    }
  }
  String::from_array(out)
}

///|
/// Find the first `:` that separates a mapping key from its value.
fn find_key_colon(text : String) -> Int32 {
  let chars = text.to_array()
  let mut i = 0
  let mut quote = 0
  while i < chars.length() {
    let c = chars[i]
    if quote == 0 {
      if c == '\'' {
        quote = 1
      } else if c == '"' {
        quote = 2
      } else if c == ':' && (i + 1 == chars.length() || is_space(chars[i + 1])) {
        return i
      }
    } else if quote == 1 {
      if c == '\'' {
        quote = 0
      }
    } else if c == '\\' && i + 1 < chars.length() {
      i = i + 1
    } else if c == '"' {
      quote = 0
    }
    i = i + 1
  }
  -1
}

///|
/// Merge a `<<` value into the current mapping entries.
fn set_entry(
  entries : Array[(String, YamlValue)],
  key : String,
  value : YamlValue,
) -> Unit {
  let mut i = 0
  while i < entries.length() {
    if entries[i].0 == key {
      entries[i] = (key, value)
      return
    }
    i = i + 1
  }
  entries.push((key, value))
}

///|
fn merge_into(entries : Array[(String, YamlValue)], value : YamlValue) -> Unit {
  match value {
    Mapping(source) =>
      for entry in source {
        let (key, item) = entry
        let mut exists = false
        for existing in entries {
          if existing.0 == key {
            exists = true
          }
        }
        if !exists {
          entries.push((key, item))
        }
      }
    Sequence(items) =>
      for item in items {
        merge_into(entries, item)
      }
    _ => ()
  }
}

///|
/// Minimal flow parser for `[...]` and `{...}`.
priv struct Flow {
  chars : Array[Char]
  mut pos : Int32
}

///|
fn flow_skip_space(flow : Flow) -> Unit {
  while flow.pos < flow.chars.length() && is_space(flow.chars[flow.pos]) {
    flow.pos = flow.pos + 1
  }
}

///|
fn parse_flow_sequence(flow : Flow, parser : Parser) -> YamlValue raise {
  flow.pos = flow.pos + 1 // [
  let items : Array[YamlValue] = []
  while true {
    flow_skip_space(flow)
    if flow.pos >= flow.chars.length() {
      break
    }
    if flow.chars[flow.pos] == ']' {
      flow.pos = flow.pos + 1
      break
    }
    items.push(parse_flow_value(flow, parser))
    flow_skip_space(flow)
    if flow.pos < flow.chars.length() && flow.chars[flow.pos] == ',' {
      flow.pos = flow.pos + 1
    }
  }
  Sequence(items)
}

///|
fn parse_flow_mapping(flow : Flow, parser : Parser) -> YamlValue raise {
  flow.pos = flow.pos + 1 // {
  let entries : Array[(String, YamlValue)] = []
  while true {
    flow_skip_space(flow)
    if flow.pos >= flow.chars.length() {
      break
    }
    if flow.chars[flow.pos] == '}' {
      flow.pos = flow.pos + 1
      break
    }
    let key = parse_flow_scalar_until(flow, [':', ',', '}'])
    flow_skip_space(flow)
    if flow.pos < flow.chars.length() && flow.chars[flow.pos] == ':' {
      flow.pos = flow.pos + 1
    }
    let value = parse_flow_value(flow, parser)
    entries.push((key, value))
    flow_skip_space(flow)
    if flow.pos < flow.chars.length() && flow.chars[flow.pos] == ',' {
      flow.pos = flow.pos + 1
    }
  }
  Mapping(entries)
}

///|
fn parse_flow_value(flow : Flow, parser : Parser) -> YamlValue raise {
  flow_skip_space(flow)
  if flow.pos >= flow.chars.length() {
    return Null
  }
  let c = flow.chars[flow.pos]
  if c == '[' {
    parse_flow_sequence(flow, parser)
  } else if c == '{' {
    parse_flow_mapping(flow, parser)
  } else if c == '"' || c == '\'' {
    let start = flow.pos
    flow.pos = flow.pos + 1
    while flow.pos < flow.chars.length() {
      if flow.chars[flow.pos] == '\\' && c == '"' {
        flow.pos = flow.pos + 2
      } else if flow.chars[flow.pos] == c {
        flow.pos = flow.pos + 1
        break
      } else {
        flow.pos = flow.pos + 1
      }
    }
    Scalar(parse_quoted(slice(flow.chars, start, flow.pos)))
  } else {
    Scalar(parse_flow_scalar_until(flow, [',', ']', '}']))
  }
}

///|
fn parse_flow_scalar_until(flow : Flow, stops : Array[Char]) -> String {
  flow_skip_space(flow)
  let out : Array[Char] = []
  while flow.pos < flow.chars.length() {
    let c = flow.chars[flow.pos]
    let mut stop = false
    for s in stops {
      if c == s {
        stop = true
      }
    }
    if stop {
      break
    }
    out.push(c)
    flow.pos = flow.pos + 1
  }
  String::from_array(out).trim().to_owned()
}

///|
/// Serialize a node to JSON.
pub fn to_json(value : YamlValue) -> String {
  let sb = StringBuilder()
  write_json(value, sb)
  sb.to_string()
}

///|
fn write_json(value : YamlValue, sb : StringBuilder) -> Unit {
  match value {
    Null => sb.write_string("null")
    Scalar(text) => {
      sb.write_string("\"")
      sb.write_string(escape_json(text))
      sb.write_string("\"")
    }
    Sequence(items) => {
      sb.write_string("[")
      let mut first = true
      for item in items {
        if !first {
          sb.write_string(",")
        }
        first = false
        write_json(item, sb)
      }
      sb.write_string("]")
    }
    Mapping(entries) => {
      sb.write_string("{")
      let mut first = true
      for entry in entries {
        let (key, item) = entry
        if !first {
          sb.write_string(",")
        }
        first = false
        sb.write_string("\"")
        sb.write_string(escape_json(key))
        sb.write_string("\":")
        write_json(item, sb)
      }
      sb.write_string("}")
    }
    Tagged(_, inner) => write_json(inner, sb)
  }
}

///|
fn escape_json(text : String) -> String {
  let sb = StringBuilder()
  for c in text.to_array() {
    if c == '"' {
      sb.write_string("\\\"")
    } else if c == '\\' {
      sb.write_string("\\\\")
    } else if c == '\n' {
      sb.write_string("\\n")
    } else if c == '\t' {
      sb.write_string("\\t")
    } else if c == '\r' {
      sb.write_string("\\r")
    } else {
      sb.write_char(c)
    }
  }
  sb.to_string()
}

///|
/// Serialize a node to YAML text.
pub fn to_yaml(value : YamlValue) -> String {
  let sb = StringBuilder()
  write_yaml(value, 0, sb)
  sb.to_string()
}

///|
fn write_yaml(value : YamlValue, indent : Int32, sb : StringBuilder) -> Unit {
  match value {
    Null => sb.write_string("null\n")
    Scalar(text) => {
      sb.write_string(scalar_text(text))
      sb.write_string("\n")
    }
    Tagged(tag, inner) => {
      sb.write_string(tag)
      sb.write_string(" ")
      write_yaml(inner, indent, sb)
    }
    Sequence(items) =>
      for item in items {
        sb.write_string(String::make(indent, ' '))
        sb.write_string("- ")
        match item {
          Scalar(text) => {
            sb.write_string(scalar_text(text))
            sb.write_string("\n")
          }
          Null => sb.write_string("null\n")
          _ => {
            sb.write_string("\n")
            write_yaml(item, indent + 2, sb)
          }
        }
      }
    Mapping(entries) =>
      for entry in entries {
        let (key, item) = entry
        sb.write_string(String::make(indent, ' '))
        sb.write_string(key)
        sb.write_string(":")
        match item {
          Scalar(text) => {
            sb.write_string(" ")
            sb.write_string(scalar_text(text))
            sb.write_string("\n")
          }
          Null => sb.write_string(" null\n")
          Tagged(tag, inner) => {
            sb.write_string(" ")
            sb.write_string(tag)
            sb.write_string(" ")
            match inner {
              Scalar(text) => {
                sb.write_string(scalar_text(text))
                sb.write_string("\n")
              }
              _ => {
                sb.write_string("\n")
                write_yaml(inner, indent + 2, sb)
              }
            }
          }
          _ => {
            sb.write_string("\n")
            write_yaml(item, indent + 2, sb)
          }
        }
      }
  }
}

///|
fn scalar_text(text : String) -> String {
  let needs_quote = text.is_empty() ||
    text.contains(": ") ||
    text.contains("#") ||
    text.contains("\n") ||
    text.has_prefix("- ") ||
    text.has_prefix("[") ||
    text.has_prefix("{") ||
    text.has_prefix("&") ||
    text.has_prefix("*") ||
    text.has_prefix("!") ||
    text.has_prefix("|") ||
    text.has_prefix(">")
  if needs_quote {
    "\"" + escape_json(text) + "\""
  } else {
    text
  }
}

///|
fn strip_indent(raw : String, n : Int32) -> String {
  let chars = raw.to_array()
  let mut i = 0
  while i < n && i < chars.length() && chars[i] == ' ' {
    i = i + 1
  }
  slice(chars, i, chars.length())
}

///|
fn trim_trailing_newlines(text : String) -> String {
  let chars = text.to_array()
  let mut end = chars.length()
  while end > 0 && (chars[end - 1] == '\n' || chars[end - 1] == '\r') {
    end = end - 1
  }
  slice(chars, 0, end)
}

///|
fn parse_block_scalar(
  parser : Parser,
  header : String,
  parent_indent : Int32,
) -> YamlValue {
  let folded = header.has_prefix(">")
  let strip = header.contains("-")
  let mut i = parser.pos
  let mut content_indent : Int32 = 999
  while i < parser.lines.length() {
    let line = parser.lines[i]
    if line.text.is_empty() {
      i = i + 1
      continue
    }
    if line.indent <= parent_indent {
      break
    }
    if line.indent < content_indent {
      content_indent = line.indent
    }
    i = i + 1
  }
  let end = i
  let body : Array[String] = []
  let mut j = parser.pos
  while j < end {
    let line = parser.lines[j]
    if line.text.is_empty() {
      body.push("")
    } else {
      body.push(strip_indent(line.raw, content_indent))
    }
    j = j + 1
  }
  parser.pos = end
  let mut text = ""
  if folded {
    let mut prev_blank = true
    for line in body {
      if line.is_empty() {
        text = text + "\n"
        prev_blank = true
      } else {
        if !prev_blank {
          text = text + " "
        }
        text = text + line
        prev_blank = false
      }
    }
  } else {
    let mut first = true
    for line in body {
      if !first {
        text = text + "\n"
      }
      first = false
      text = text + line
    }
  }
  if strip {
    Scalar(trim_trailing_newlines(text))
  } else {
    Scalar(trim_trailing_newlines(text) + "\n")
  }
}
