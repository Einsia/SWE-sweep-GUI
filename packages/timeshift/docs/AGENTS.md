# Agent configuration

Set `agent.backend` to `codex` or `claude-code`. The pinned CLI versions appear in `config/package.json`. Configure your model identifier, supported reasoning effort, provider endpoint and credential file explicitly.

For Codex, start from `config/run.example.json` and `config/provider.example.toml`. For Claude Code, use `config/run.claude-code.example.json` and `config/provider.claude-code.example.toml`. Copy these examples outside the package before adding credentials.

Claude Code requires an Anthropic Messages-compatible endpoint supporting streaming, tool use, token counting and image inputs. A Responses-only endpoint needs a separate protocol gateway. Configure the service base URL without a messages suffix. The relay appends the required API routes. `auth_mode = "api_key"` uses the API key header; `auth_mode = "auth_token"` uses Bearer authorization.

Claude reasoning effort is optional and must be supported by the CLI and selected model. For a provider that rejects adaptive thinking fields, set `disable_thinking = true` in its provider configuration and omit `agent.reasoning_effort`. Codex requires an explicit supported effort.

The Judge has its own Responses provider configuration. Both agent backends use the same task budget, submission command, isolation and artifact acceptance rules.
