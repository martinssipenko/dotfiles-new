# Local Markdown Review App Design

**Date:** 2026-04-21

## Goal

Build a local-first browser application for editing Markdown documents and leaving inline comments on selected source text, with comments stored outside the Markdown file and exposed through a local agent-facing API.

The target workflow is:

1. Coding agents generate plans or documentation as `.md` files.
2. The user opens those files in the app, edits them, and leaves comments on selected text.
3. A future agent skill reads those comments with exact document context.
4. The agent updates the Markdown and explicitly resolves the comments it addressed.

## Context

The surrounding toolchain already includes editor and Obsidian-oriented workflows in this repo, including a recent design for opening Markdown files from Sublime Text in Obsidian. This app should complement that workflow rather than replace it.

The app is local-first. The source of truth for documents remains normal Markdown files on disk. Comments must not be embedded in the Markdown itself. Instead, they must live in sidecar files with deterministic anchors back to the source text.

The app is intended for a single-user local workflow in v1. There is no requirement for remote sync, collaboration, or authentication.

## Non-Goals

- Multi-user collaboration or shared comment state.
- Cloud storage, auth, or remote synchronization.
- WYSIWYG Markdown editing.
- Threaded comments.
- Fuzzy automatic comment relocation.
- Comments attached to rendered HTML instead of source Markdown.
- Implicit comment resolution based only on nearby edits.

## Recommended Approach

Build the product as three local pieces:

- A browser frontend running on `localhost`.
- A local helper service that owns filesystem access, parsing, anchoring, persistence, and validation.
- A CLI backed by the helper service for agent workflows.

This is preferred over:

- A pure browser implementation using only the File System Access API, because agent integration would become awkward and browser permission state would be brittle.
- A packaged desktop shell such as Tauri or Electron for v1, because local helper plus browser UI gives the same workflow with less operational weight.

## High-Level Architecture

### Frontend

The frontend is a local web app used for:

- Opening Markdown files from a local project.
- Editing raw Markdown text.
- Selecting text ranges in source Markdown.
- Creating comments for those ranges.
- Viewing comment markers inline or in a synchronized comments panel.
- Resolving, reopening, or manually reattaching comments.

The frontend should not directly implement anchor truth or comment persistence rules. It should always go through the helper service.

### Helper Service

The helper service runs locally and owns:

- File reads and writes.
- Markdown parsing and source-range validation.
- Sidecar comment file persistence.
- Anchor validation after saves or agent edits.
- Comment lifecycle rules.
- The HTTP API consumed by the browser frontend.
- The domain logic reused by the CLI.

This keeps anchor behavior and persistence rules centralized instead of duplicating them between the browser UI and agent tooling.

### CLI

The CLI is the stable contract for coding agents. It should expose structured commands for listing comments, exporting anchored context, validating anchors after edits, and resolving comments explicitly.

The CLI may either call the local HTTP helper or share the same application code directly, but the domain behavior must match the helper service exactly.

## Data Model

### Primary Document

Markdown files remain unchanged as the main document format, for example:

- `docs/plan.md`

### Sidecar Comment File

Each Markdown file has an adjacent sidecar file, for example:

- `docs/plan.md.comments.json`

This keeps the Markdown clean while making comment state local, explicit, and easy for tooling to discover.

### Comment Record

Each comment record should include:

- `id`
- `target_file`
- `selected_text`
- `start_offset`
- `end_offset`
- `start_line`
- `end_line`
- `excerpt_before`
- `excerpt_after`
- `comment_body`
- `status`
- `created_at`
- `updated_at`

Supported statuses in v1:

- `open`
- `resolved`
- `needs_reattach`

The combination of exact offsets, selected text, and surrounding excerpts defines the anchor contract.

## Editor Design

The app should use a source Markdown editor rather than rendered-document annotation. Comments attach to source text selections, not to rendered DOM ranges.

Why:

- The future agent will edit the raw Markdown file.
- Source-based selection keeps anchoring aligned with the actual file contents.
- Rendered Markdown annotation would introduce harder mapping problems around formatting syntax and DOM normalization.

### Comment Creation Flow

When the user creates a comment:

1. The user selects text in the Markdown source.
2. The frontend sends the file path, selection range, selected text, and surrounding context to the helper.
3. The helper validates the request against the current file contents.
4. The helper writes the comment record to the sidecar file.
5. The frontend updates the editor markers and comments panel.

### Review UX

The UI should provide two synchronized surfaces:

- The main editor.
- A comments panel.

Selecting a comment in the panel should jump to and highlight the source range in the editor. Selecting commented text in the editor should focus the corresponding comment in the panel.

`needs_reattach` comments should be visually distinct and easy to review.

## Anchoring Rules

The user explicitly chose conservative exact anchoring.

### Validation Behavior

After document changes, the helper should revalidate affected comments:

- If the stored range and selected text still match, keep the comment attached.
- If the stored range no longer matches the expected text, mark the comment `needs_reattach`.
- Do not automatically move the comment to a nearby region.

### Rationale

This avoids silent anchor drift after human or agent edits. In this workflow, incorrect confidence is worse than extra review work. Exact anchoring makes failures visible and auditable.

## Agent Interface

The helper should expose both HTTP endpoints and a CLI, with the CLI as the primary agent interface.

Illustrative CLI surface:

- `mdreview comments list path/to/file.md`
- `mdreview comments show <comment-id>`
- `mdreview comments export path/to/file.md --open`
- `mdreview comments validate path/to/file.md`
- `mdreview comments resolve <comment-id>`
- `mdreview comments reopen <comment-id>`
- `mdreview comments reattach <comment-id> --start <n> --end <n>`

### Export Contract

The export command should return structured JSON containing:

- comment metadata
- file path
- anchor status
- selected text
- surrounding excerpt
- current heading path when derivable from the Markdown structure

This gives a future skill enough context to understand what the user was referring to and act on it safely.

### Resolution Workflow

Comment resolution must be explicit.

Recommended agent workflow:

1. Export open comments for a file.
2. Edit the Markdown document.
3. Validate anchors.
4. Explicitly resolve comments the agent believes it addressed.
5. Leave unmatched comments as `needs_reattach` for human review.

The system should not auto-resolve comments just because nearby text changed.

## API Shape

The browser frontend should use a local HTTP API on `localhost`.

Define the v1 HTTP surface as:

- `GET /api/files?root=...`
- `GET /api/file?path=...`
- `PUT /api/file`
- `GET /api/comments?path=...`
- `POST /api/comments`
- `POST /api/comments/:id/resolve`
- `POST /api/comments/:id/reopen`
- `POST /api/comments/:id/reattach`
- `POST /api/comments/validate`

Boundary rules:

- The frontend uses HTTP only.
- Agent tooling uses the CLI only.
- Both frontend and CLI rely on the same domain rules and persistence logic.

## Stack Recommendation

Recommended v1 stack:

- Frontend: React
- Editor: CodeMirror or equivalent source editor with precise selection APIs
- Helper service: Node.js with TypeScript
- CLI: Node.js with TypeScript, sharing the helper's domain layer
- Storage: adjacent JSON sidecar files

Node.js and TypeScript are preferred because the frontend and local backend can share types, validation logic, and comment schemas.

## V1 Scope

### In Scope

- Open a local project or folder.
- Browse and open Markdown files.
- Edit Markdown source text.
- Select source text and create comments.
- Persist comments in adjacent sidecar JSON files.
- Show inline comment markers and a comments panel.
- Validate exact anchors on save and on explicit validation.
- Resolve, reopen, and manually reattach comments.
- Expose a local CLI and helper API for agent access.

### Out Of Scope

- Threaded comments.
- Rich collaborative features.
- Cross-device sync.
- Fuzzy anchor relocation.
- Comments on rendered Markdown output.
- Automatic suggestion mode similar to word processors.

## Risks And Mitigations

### Anchor Correctness

Risk:
Selection state in the frontend could diverge from persisted offsets or file contents.

Mitigation:
The helper must validate every create, update, and reattach action against the live file contents before persistence.

### Agent Edit Drift

Risk:
An agent may change document content in a way that invalidates multiple comments.

Mitigation:
Run explicit validation after agent edits and mark broken comments as `needs_reattach` instead of silently relocating them.

### UI Complexity

Risk:
A fully capable editor plus review experience can expand in scope quickly.

Mitigation:
Keep v1 source-based, local-only, and single-user. Defer threading, rendered annotation, and collaboration.

## Testing Strategy

Testing should cover the helper domain layer before broad UI polish.

### Domain Tests

- Create comment on a valid source range.
- Reject comment creation when range and selected text do not match the file.
- Preserve comments when unrelated edits do not affect their anchor.
- Mark comments `needs_reattach` when the exact range no longer matches.
- Resolve and reopen comments explicitly.

### Integration Tests

- Edit a Markdown file through the frontend and confirm sidecar persistence.
- Create a comment, reload the file, and confirm markers and panel state.
- Simulate an external file edit, then validate and confirm anchor status updates.
- Export comments through the CLI and verify the returned JSON contract.

## Open Questions Resolved

- Comments live in sidecar files, not in Markdown.
- Anchoring is exact-first only, with no fuzzy relocation in v1.
- The app is local-first with no server-backed sync in v1.
- The app is a full Markdown editor, not just a review overlay.
- Agents consume comments through a helper-owned CLI and API rather than reading browser state.

## Recommendation

Implement v1 as a local web app on `localhost` backed by a Node helper service and CLI. Use source-based Markdown editing, adjacent JSON sidecars for comments, exact anchor validation, and explicit comment resolution.

This shape most directly supports the intended workflow: agents generate Markdown, the user reviews and annotates it with precise source-linked comments, and future automation consumes those comments through a stable local contract.
