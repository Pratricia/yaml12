# yaml12

A full-featured YAML 1.2 parser and emitter for MoonBit.

`moonbit-community/yaml` is the **simplified version**: a JSON-oriented subset.
`yaml12` is the **complete counterpart**: it covers the features real
configuration files actually use.

## Status

- 34 unit tests, all passing
- `moon check --deny-warn`, `moon fmt`, `moon test` clean
- GitHub Actions green
- published on mooncakes.io as `Pratricia/yaml12@0.1.0`
- `yaml-test-suite` (data-2022-01-17): valid 251/255 (98.4%), overall
  251/333 (75.4%)

Known limitations: invalid YAML rejection is not strict yet, and complex
keys (`? key`) are not supported. Both are documented in `docs/roadmap.md`.

## Simplified vs complete

| Capability | simplified yaml | yaml12 |
|---|---|---|
| block mapping / sequence | partial | yes |
| flow `[...]` / `{...}` | partial | yes |
| anchors / aliases | no | yes |
| tags | no | yes |
| multi-document | no | yes |
| merge key | no | yes |
| block scalars `\|` / `>` | no | yes |
| output | JSON direction | YAML + JSON |
| official test suite | not run | valid 98.4%, overall 75.4% |

## Install

```bash
moon add Pratricia/yaml12
```

Published on mooncakes.io: https://mooncakes.io/docs/Pratricia/yaml12

## Features

- block mappings and sequences
- flow sequences and mappings
- single- and double-quoted scalars with escapes
- block scalars `|` / `>`, including chomping
- anchors and aliases
- tags (`!!str`, `!!int`, ...)
- multi-document streams
- merge keys with explicit-key override
- `YamlValue` data model
- YAML and JSON emitters
- CLI that accepts a YAML string

## Build and test

```bash
moon check --deny-warn
moon test
moon run cmd/main
moon run cmd/main -- "name: yaml12"
```

## Examples

Real-world samples live in `examples/`:

- `examples/kubernetes.yaml`
- `examples/docker-compose.yaml`
- `examples/ci.yaml`

Check them with:

```bash
powershell -ExecutionPolicy Bypass -File scripts/check-examples.ps1
```

## Project layout

```
yaml12.mbt              parser and data model
yaml12_test.mbt         black-box tests
cmd/main/main.mbt       CLI
examples/               real-world configuration samples
scripts/                example checker and conformance runner
docs/design.md          parser pipeline and design decisions
docs/roadmap.md         known limitations and next steps
```

## Conformance

```bash
powershell -ExecutionPolicy Bypass -File scripts/conformance.ps1
```

Against `yaml-test-suite` `data-2022-01-17` (333 cases):

| Set | Pass | Total |
|---|---|---|
| valid YAML accepted | 251 | 255 |
| invalid YAML rejected | 0 | 78 |
| overall | 251 | 333 (75.4%) |

The parser is intentionally lenient today: it accepts most valid documents,
but does not yet reject every invalid one.

## Proposal

### Basic information

- Project: **yaml12: a full-featured YAML 1.2 parser and emitter for MoonBit**
- Participant: Pratricia
- Repository: https://github.com/Pratricia/yaml12
- Direction: MoonBit configuration parsing infrastructure / developer tooling
- Porting project: no (original implementation)

### Summary

MoonBit's existing `moonbit-community/yaml` is a simplified subset oriented
around converting JSON-like data. It does not handle anchors, tags,
multi-document streams, merge keys or block scalars, which real configuration
files rely on. `yaml12` is the complete counterpart: it implements those
features, ships a `YamlValue` model, YAML and JSON emitters, and a CLI.

### Scope

In scope:

- block mappings and sequences, flow collections, quoted scalars
- block scalars with chomping
- anchors/aliases, tags, multi-document streams, merge keys
- YAML and JSON output, CLI
- unit tests, real-world examples, conformance runner, CI

Out of scope:

- the full YAML 1.1 type system
- complex keys (`? key`)
- editors, UI, network services
- API compatibility with the existing yaml package

### Verification

- 34 unit tests, all passing
- `moon check --deny-warn` clean on Linux, macOS and Windows
- yaml-test-suite data-2022-01-17: valid 251/255 (98.4%), overall 251/333 (75.4%)

### References

- YAML 1.2 specification: https://yaml.org/spec/1.2.2/
- yaml-test-suite: https://github.com/yaml/yaml-test-suite
- yaml-rust2: https://github.com/Ethiraric/yaml-rust2

## Review checklist

| Requirement | Status |
|---|---|
| MoonBit as the main language | yes |
| public repository | yes |
| clear commit history | 15+ commits |
| README with usage and examples | yes |
| CI covers check / build / test | yes |
| runnable example | yes |
| published to mooncakes.io | yes (`0.1.0`) |
| OSI license | Apache-2.0 |

## License

Apache-2.0.

## References

- YAML 1.2 specification: https://yaml.org/spec/1.2.2/
- yaml-test-suite: https://github.com/yaml/yaml-test-suite
- yaml-rust2 (reference implementation): https://github.com/Ethiraric/yaml-rust2

