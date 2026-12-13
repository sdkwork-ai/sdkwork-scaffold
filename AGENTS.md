# Repository Guidelines

## SDKWORK Soul

Read `../sdkwork-specs/SOUL.md` before executing repository tasks. Evidence before completion; stop on ambiguity.

## SDKWORK Standards

This repository follows `../sdkwork-specs/README.md`. It is a tooling/standards repository, not an application. Do not copy global standard bodies locally.

## Application Identity

`repository-kind: standards`. There is no `agent.app.config.json`; this repository owns the project generator, templates, and generator tests.

## Local Dictionary Structure

- `bin/` — CLI entrypoint.
- `lib/` — argument parsing, variable creation, template rendering, generation, and verification.
- `templates/` — repository and architecture-specific application template groups.
- `tests/` — generator unit and integration tests.
- `scripts/regression-matrix.mjs` — repeatable eight-architecture generation and toolchain regression.
- `scaffold.config.mjs` — architecture and template-group registry.
- `components.config.mjs` — common-component catalog resolved from sibling SDK manifests.

## Spec Resolution Order

1. This `AGENTS.md`.
2. `scaffold.config.mjs` and the nearest template.
3. `../sdkwork-specs/README.md`.
4. Task-specific global specs.
5. Implementation files.

## Required Specs By Task Type

| Task | Required specs |
| --- | --- |
| Generator code | `CODE_STYLE_SPEC.md`, `NAMING_SPEC.md`, `TYPESCRIPT_CODE_SPEC.md` |
| Template change | the generated artifact's owning global spec (workspace, app manifest, selected architecture, component specs) |
| Component catalog change | `APP_COMPOSITION_SPEC.md`, `APP_SDK_INTEGRATION_SPEC.md`, `COMPONENT_SPEC.md`, and the component repository's `sdk-manifest.json` |
| Generated repository baseline | `SDKWORK_WORKSPACE_SPEC.md`, `REPOSITORY_BASELINE_SPEC.md`, `DOCUMENTATION_SPEC.md` |
| Generated app surface | `APPLICATION_SPEC.md`, `APP_PC_ARCHITECTURE_SPEC.md` / `APP_H5_ARCHITECTURE_SPEC.md`, the matching UI spec |
| Delete or overwrite | `DESTRUCTIVE_OPERATION_SPEC.md`, `CODE_STYLE_SPEC.md` §8 |
| Repair or restore | `ROLLBACK_RESTRICTION_SPEC.md`, `SOUL.md` §5.1 |

## Code Style Rules

- Keep the CLI thin; generation logic belongs in `lib/`.
- Validate all user input before touching the filesystem.
- Refuse non-empty targets unless a scaffold marker and `--force` are present.
- Never render a path outside the target root.
- Reject unknown and unresolved template tokens.
- Tests must not depend on a live `sdkwork-specs` checkout or network.

## Build, Test, and Verification

```bash
pnpm test
pnpm check
pnpm regression
node bin/sdkwork-scaffold.mjs --list
node bin/sdkwork-scaffold.mjs --list-components
node bin/sdkwork-scaffold.mjs --list-presets
```

## Agent Execution Rules

- Run `pnpm check` after template changes.
- When changing a generated file, change the template and generator test, not a generated project.
- Do not add fixture projects or generated output to this repository.
- Development happens on `main`.

## App SDK Consumer Imports

Not applicable. This repository generates no SDK client and consumes no generated SDK.

## HTTP API Response Envelope

Not applicable. This repository owns no HTTP API.

## Human Review Rules

Review is required for changes to the generated root layout, app manifest template, agent entrypoints, lifecycle command surface, overwrite behavior, or template-variable contract.

<!-- SDKWORK-TENANT-IDENTITY-STANDARD: v1 -->
## Tenant Identity Is Server-Resolved (API_SPEC §10, FRONTEND_SPEC §6)

The caller's tenant and organization are resolved by the server from the verified credential.
A client does not choose them.

- A client MUST NOT supply `tenantId`, `organizationId`, `tenant_id`, `organization_id`,
  `X-Tenant-Id`, or an equivalent value to identify **the caller's own** tenant or organization.
  Ordinary business traffic is authenticated by `Authorization` and `Access-Token` alone; the
  server resolves ambient scope from those credentials. Passing the caller's own tenant id is a
  defect even when the server would verify it, because it creates a second tenant authority that
  disagrees across surfaces — a desktop WebView and a browser tab hold separate token stores — and
  then fails closed for reasons unrelated to the request.
- A client MUST NOT decode a JWT to obtain `tenant_id`, `organization_id`, `user_id`, or any
  authorization-bearing claim and send it as request context. A tenant value the server
  *projected* into a session response MAY be read for display, but it is not a credential.
- The only permitted client-supplied tenant and organization ids are **target** ids of an
  administration operation: tenant or organization CRUD, cross-tenant membership, installation or
  application provisioning, or an organization-scoped business resource the caller is explicitly
  authorized to act in. Those operations are `backend-admin` or platform scoped, declare a
  platform/cross-tenant permission, and are verified server-side; a caller lacking the permission
  is rejected with `40301`/`40303`, never silently defaulted to a scope.
- When a client cannot resolve a tenant projection, it MUST still send the request with its
  credential and let the server resolve scope or reject it. A client-side throw before dispatch is
  a defect: it makes routing, account-group selection, and mock accounts unreachable and surfaces
  as "the request was never sent".

Authority: `../sdkwork-specs/API_SPEC.md` section 10, `../sdkwork-specs/FRONTEND_SPEC.md` section 6.

Verification (from the repository root):

```bash
node ../sdkwork-specs/tools/check-api-operation-patterns.mjs --workspace .
node ../sdkwork-specs/tools/sync-agent-tenant-identity-standard.mjs --root . --check
```

The first fails when a protected contract declares a current-tenant selector; the second fails
when this block is out of date.
<!-- /SDKWORK-TENANT-IDENTITY-STANDARD: v1 -->

<!-- SDKWORK-INT64-WIRE-STANDARD: v1 -->
## Int64/LONG Values Cross the JSON Boundary as Decimal Strings (API_SPEC §13.6)

Every 64-bit integer value — Rust `i64`/`u64`, Java `long`, Go `int64`/`uint64`, C# `long`/`ulong` —
MUST cross the HTTP JSON boundary as a decimal string. Native numeric types stay numeric
inside the server, the database, and domain code; only the wire representation is a string.
The rule is decided by the type's range, never by today's sample values: ids currently below
`Number.MAX_SAFE_INTEGER` (2^53) are still strings, because the next allocated id may pass 2^53
and silently round in every JavaScript client, replaying wrong ids into lookups. No frontend
change can recover digits already lost to JSON number parsing, so the backend owns this rule.

- OpenAPI `int64` properties and parameters MUST be `type: string`, `format: int64`, a decimal
  `pattern`, and `x-sdkwork-int64-string: true`. `type: integer, format: int64` is a contract
  violation: generated TypeScript SDKs then emit `number` and browsers round past 2^53.
- Generated TypeScript SDKs MUST keep `int64` as `string` (request bodies, responses, path and
  query parameters, arrays, maps). Frontend code MUST NOT convert ids, snowflake ids, versions,
  sequence numbers, byte counters, or monetary minor units to `number` for storage, comparison,
  formatting, or submission — round-tripping a string through `Number` is a violation even when
  the current sample survives it.
- Rust response DTOs MUST serialize 64-bit wire fields with
  `#[serde(with = "sdkwork_utils_rust::serde_int64")]` (`i64`) or
  `#[serde(with = "sdkwork_utils_rust::serde_uint64")]` (`u64`), or the `::option` variant; other
  languages' HTTP adapters MUST write the same decimal strings. Request boundaries MUST parse
  inbound int64 strings (accepting the legacy numeric form only where a lenient reader is
  documented) and pass native numerics into domain and database code.
- The only exemption is a document declared `x-sdkwork-int64-openai-compat: true` mirroring a
  third-party wire protocol whose values stay below 2^53 (API_SPEC §13.6); the marker MUST be
  present on the authority and every derived mirror.

Authority: `../sdkwork-specs/API_SPEC.md` section 13.6, `../sdkwork-specs/SDK_SPEC.md` (generated SDK int64 mapping).

Verification (from the repository root):

```bash
node ../sdkwork-specs/tools/check-api-operation-patterns.mjs --workspace .
node ../sdkwork-specs/tools/sync-agent-int64-wire-standard.mjs --root . --check
```

The first fails when a contract declares `type: integer, format: int64` or omits the int64-string
marker; the second fails when this block is out of date.
<!-- /SDKWORK-INT64-WIRE-STANDARD: v1 -->
