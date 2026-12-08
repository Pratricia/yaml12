///|
/// Demo CLI for yaml12.
///
/// Run with:
///   moon run cmd/main
fn main {
  let sample = "# sample config\nname: yaml12\nversion: 0.1.0\nmeta:\n  tags:\n    - yaml\n    - parser\n  flow: {a: 1, b: [x, y]}\nbase: &b\n  x: 1\ncopy: *b\n"
  try {
    let doc = @lib.parse(sample)
    println("== JSON ==")
    println(@lib.to_json(doc))
    println("== YAML ==")
    println(@lib.to_yaml(doc))
  } catch {
    error => println("parse error: " + error.to_string())
  }
}
