# ChatGPT package metadata

The listing, review test cases and MCP connection for the ChatGPT plugin directory. They're kept here, next to the skills they ship with, so both directories are built from one source.

- `chatgpt-plugin.json` becomes `plugin.json` at the root of the ChatGPT ZIP.
- `chatgpt-mcp.json` becomes `mcp.json` at the root of the ChatGPT ZIP.

Claude Code doesn't read this folder. The ZIP is built by `scripts/build-openai-plugin.sh` in the OverDeduct app repository. Build scripts aren't kept in this repository, because Claude's plugin directory only accepts Markdown, text, JSON, YAML and images from organizations that aren't Verified.
