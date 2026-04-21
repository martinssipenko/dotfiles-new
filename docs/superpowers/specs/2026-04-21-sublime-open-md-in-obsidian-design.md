# Sublime Open Markdown In Obsidian Design

**Date:** 2026-04-21

## Goal

Add a Sublime Text command palette action that opens the active Markdown file in Obsidian.

## Context

This dotfiles repo already manages Sublime Text user configuration under `sublime/User/`. There is no existing custom Sublime plugin in the repo yet, so this feature should be implemented as a small user plugin plus a command palette entry.

The target environment is macOS. Obsidian supports `obsidian://` URIs and can open a note by filesystem path when the path belongs to a vault. If the current Markdown file is not already inside a known vault, the desired behavior is to open the file's containing folder as the vault.

## Non-Goals

- Cross-platform launcher support for Windows or Linux.
- Vault discovery logic implemented inside the Sublime plugin.
- Support for non-Markdown files.
- Prompting the user to choose a vault.

## Recommended Approach

Use a Sublime Text window command that constructs an `obsidian://open?path=...` URI for the active file and asks macOS to open that URI. This keeps the plugin small and delegates vault resolution to Obsidian.

This is preferred over:

- Obsidian CLI integration, which adds an unnecessary dependency.
- AppleScript-driven UI automation, which is more brittle than URI-based automation.

## User Experience

### Command Palette

Add one command palette entry:

- `Obsidian: Open Current Markdown File`

### Happy Path

When the active view is a saved `.md` file:

1. Read the file's absolute path from Sublime.
2. URI-encode the path.
3. Build `obsidian://open?path=<encoded-absolute-path>`.
4. Open the URI via macOS.
5. Show a short status message in Sublime confirming the handoff.

### Outside Existing Vault

If the current Markdown file is outside any already known Obsidian vault, the command should still pass the absolute file path to Obsidian and rely on Obsidian to open the file's containing folder as a vault, matching the user's requested behavior.

### Error Cases

The command should not crash. It should show a concise Sublime status or dialog message for:

- No active view.
- File has never been saved.
- Active file does not end with `.md`.
- The macOS launcher command fails.

## File Structure

### New Files

- `sublime/User/open_in_obsidian.py`
  Contains the Sublime command implementation.

- `sublime/User/Default.sublime-commands`
  Adds the command palette entry if the file does not already exist.

## Command Design

Implement a `WindowCommand`, for example `open_current_markdown_in_obsidian_command`.

Responsibilities:

- Access the active view from the current window.
- Validate that the active file exists and is Markdown.
- Convert the local path into an Obsidian URI.
- Launch the URI with a macOS-compatible mechanism.
- Report success or failure through Sublime UI feedback.

Avoid editor-side vault inference. The plugin only needs to know the active file path.

## macOS Launch Strategy

Use Python's standard library to call the macOS `open` command with the generated `obsidian://...` URI.

Why:

- It matches the repo's target platform.
- It avoids extra dependencies.
- It is simpler than invoking AppleScript.

## Testing Strategy

There is no existing automated Sublime plugin test harness in this repo, so validation should be lightweight and pragmatic:

1. Keep the URI builder and Markdown-file validation logic isolated enough to reason about.
2. Validate syntax by compiling the plugin module with Python.
3. Manually verify the command from Sublime's command palette against:
   - A Markdown file inside an Obsidian vault.
   - A Markdown file outside any existing Obsidian vault.
   - An unsaved buffer or non-Markdown file.

## Risks And Mitigations

### Obsidian URI Behavior

Risk:
Obsidian may handle `path=` differently depending on whether a containing vault is already registered.

Mitigation:
Keep the plugin thin and manual-test both supported scenarios on the target machine.

### Command Palette File Merge

Risk:
If `Default.sublime-commands` is introduced later for other commands, overwriting it could discard entries.

Mitigation:
If the file does not exist, create it with one entry. If it exists during implementation, append the new entry instead of replacing the file.

## Open Questions Resolved

- Markdown-only support: yes.
- When the file is outside a vault: open its containing folder in Obsidian as the vault.
- Entry point: Sublime command palette.
