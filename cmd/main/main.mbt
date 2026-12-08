///|
/// Demo CLI for yaml12.
///
/// Run with:
///   moon run cmd/main
fn main {
  let sample = "# sample config\nname: yaml12\nversion: 0.1.0\ndescription: full YAML 1.2 parser for MoonBit\n"
  try {
    let entries = @lib.parse(sample)
    println("parsed " + entries.length().to_string() + " entries:")
    println(@lib.render(entries))
  } catch {
    error => println("parse error: " + error.to_string())
  }
}
