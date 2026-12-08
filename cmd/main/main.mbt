///|
/// yaml12 CLI.
///
/// With a path:
///   moon run cmd/main -- tests/sample.yaml
/// prints JSON for that file.
///
/// Without a path it prints a built-in sample as JSON and YAML.
async fn main {
  let args = @env.args()
  let input = if args.length() > 1 {
    @fs.read_text(args[1])
  } else {
    "# sample config\nname: yaml12\nversion: 0.1.0\nmeta:\n  tags:\n    - yaml\n    - parser\n  flow: {a: 1, b: [x, y]}\nbase: &b\n  x: 1\ncopy: *b\n"
  }
  try {
    let doc = @lib.parse(input)
    if args.length() > 1 {
      println(@lib.to_json(doc))
    } else {
      println("== JSON ==")
      println(@lib.to_json(doc))
      println("== YAML ==")
      println(@lib.to_yaml(doc))
    }
  } catch {
    error => println("parse error: " + error.to_string())
  }
}
