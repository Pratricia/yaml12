///|
/// A value in a YAML document.
///
/// This demo only implements scalar values for the flat mapping subset.
/// Nested mappings, sequences, anchors and tags land in the full parser.
pub enum YamlValue {
  Scalar(String)
}

///|
/// Parse a flat YAML mapping into key/value pairs.
///
/// Supported in this demo:
/// - `key: value`
/// - comments starting with `#`
/// - blank lines
///
/// This is intentionally small. It exists to prove the toolchain and
/// the shape of the public API before the full YAML 1.2 parser lands.
pub fn parse(input : String) -> Array[(String, YamlValue)] raise {
  let entries : Array[(String, YamlValue)] = []
  for raw in input.split("\n") {
    let line = raw.trim()
    if line.is_empty() {
      continue
    }
    if line.has_prefix("#") {
      continue
    }
    match line.split_once(":") {
      Some(pair) => {
        let (raw_key, raw_value) = pair
        let key = raw_key.trim().to_owned()
        let value = raw_value.trim().to_owned()
        if key.is_empty() {
          raise Failure("empty key")
        }
        entries.push((key, Scalar(value)))
      }
      None => raise Failure("invalid line: " + line.to_owned())
    }
  }
  entries
}

///|
/// Render parsed entries back to a simple YAML-like text form.
pub fn render(entries : Array[(String, YamlValue)]) -> String {
  let mut out = ""
  for entry in entries {
    let (key, value) = entry
    match value {
      Scalar(text) => out = out + key + ": " + text + "\n"
    }
  }
  out
}
