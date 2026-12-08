# yaml12

A full-featured YAML 1.2 parser and emitter for MoonBit.

If the existing `moonbit-community/yaml` is the simplified version, `yaml12`
is the complete counterpart.

> Status: core implementation. Block and flow collections, quoted scalars,
> anchors/aliases, tags, multi-document streams, merge keys, and YAML/JSON
> emitters and block scalars (`|`, `>`) are implemented and covered by unit
> tests. On the official `yaml-test-suite` (data-2022-01-17) valid-case
> acceptance is 246/255 (96.5%). Strict rejection of invalid YAML is next.

## Why

The existing MoonBit YAML package describes itself as a **simplified YAML
subset that can be converted to JSON**. It does not support:

- anchors and aliases
- tags (`!!str`, `!!int`, ...)
- multi-document streams (`---`)
- merge keys (`<<`)
- complex keys

That is enough for simple JSON-like data, but not for real configuration
files: Kubernetes manifests, Docker Compose, CI configs and multi-environment
settings all rely on those features.

`yaml12` fills that gap: it implements the YAML 1.2 core schema plus the
features real configs need, and uses the official `yaml-test-suite` as an
objective measure for the conformance work that follows.

## Proposal

### Pain point and ecosystem position

MoonBit has parsers and JSON Schema validators, but no full YAML 1.2
implementation. The existing package is explicitly a JSON-oriented subset:
the simplified version. `yaml12` is the complete version that covers the
features real configuration files need.
`yaml12` is not a re-implementation of the same subset; it adds the spec
features that real configuration files need.

### Scope

In scope:

- YAML 1.2 core schema
- block and flow collections
- anchors and aliases
- tags
- multi-document streams
- `YamlValue` data model
- emitter
- `yaml2json` CLI
- `yaml-test-suite` conformance runner

Out of scope:

- the complete YAML 1.1 type system
- every complex-key edge case
- editor, UI or network services
- API compatibility with the existing package

### Implementation path

1. Scanner: indentation, scalars, comments, flow tokens
2. Parser: block/flow structures, anchors/aliases, tags, documents
3. Composer: build `YamlValue`
4. Emitter: serialize `YamlValue`
5. Differential tests against `yaml-test-suite`

Key difficulties: indentation-sensitive grammar, implicit typing boundaries,
anchor/alias scope and cycles.

### Increment over the existing package

| Capability | existing yaml | yaml12 |
|---|---|---|
| anchors / aliases | no | yes |
| tags | no | yes |
| multi-document | no | yes |
| merge key | no | yes |
| official test suite | not run | valid 96.5%, overall 73.9% |

### Plan

| Week | Work |
|---|---|
| 1 | repository, scanner, CI |
| 2 | parser, anchors/aliases, tags, documents |
| 3 | composer, emitter, CLI, tests |
| 4 | edge cases, README, examples, submission |

## Usage

```bash
moon run cmd/main
moon run cmd/main -- "name: yaml12"
moon test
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

## Design

- `docs/design.md`: parser pipeline, indentation, anchors, block scalars
- `docs/roadmap.md`: strict error detection, YAML 1.1 types, conformance targets

## Conformance

```bash
powershell -ExecutionPolicy Bypass -File scripts/conformance.ps1
```

Against `yaml-test-suite` `data-2022-01-17` (333 cases):

| Set | Pass | Total |
|---|---|---|
| valid YAML accepted | 246 | 255 |
| invalid YAML rejected | 0 | 78 |
| overall | 246 | 333 (73.9%) |

The parser is intentionally lenient today: it accepts most valid documents,
but does not yet reject every invalid one. Strict error detection is the next
milestone.

## License

Apache-2.0.

## References

- YAML 1.2 specification: https://yaml.org/spec/1.2.2/
- yaml-test-suite: https://github.com/yaml/yaml-test-suite
- yaml-rust2 (reference implementation): https://github.com/Ethiraric/yaml-rust2
