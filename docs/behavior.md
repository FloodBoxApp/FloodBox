# Flood Box behavior

## Application

- Launching Flood Box opens its native desktop window.
- The home view lists available tools and allows the user to open one.
- Each tool owns its inputs, progress, result, cancellation and error states.
- Long-running work must not block the window event loop.
- Jobs report progress and can be cancelled when the underlying operation
  supports cancellation.
- File operations never silently overwrite an existing destination.
- Errors identify the affected file and the reason the operation failed.

## Transcription (planned)

- Accept supported audio and video files as input.
- Let the user choose an installed local model and transcription options.
- Show processing progress and allow cancellation where supported.
- Export transcript text and timestamped formats when available.
- Work offline after the model has been installed.

## Conversion (planned)

- Identify the input format and offer only compatible output formats.
- Preserve the source file unless the user explicitly requests deletion.
- Write to a user-selected destination and avoid accidental overwrite.
- Report conversion failures without leaving a partial output presented as
  successful.

## Compression (planned)

- Support creating and extracting supported archive formats.
- Show the selected files and destination before starting an operation.
- Prevent path traversal when extracting untrusted archives.
- Report skipped, failed and completed entries separately.

## Platform and packaging requirements

- Provide native builds for Windows, macOS and Linux.
- Ship required native runtime libraries with the application or link them
  statically where licensing and platform rules permit.
- Do not require users to install a language runtime or command-line tools.
- Keep large optional AI models outside the base application package.
