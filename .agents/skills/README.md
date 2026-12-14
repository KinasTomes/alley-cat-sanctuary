# Project skills

These skills are installed only in this repository under .agents/skills.

Upstream: https://github.com/Intelfy-Co/virality-skills
Pinned upstream commit: 7726734e2c645781b3eb4f3fa7bb62b77bc71ff7
Installed versions: roblox-thumbnails 0.8.0, roblox-ui-packs 0.8.0.

Both complete skill directories were installed with the Codex skill-installer helper and --dest pointing here. The upstream MIT license is included with each skill. No global skill or plugin configuration was changed.

- roblox-thumbnails researches references and produces Roblox thumbnail/game-icon briefs and exports.
- roblox-ui-packs browses UI assets and remixes selected packs. Its offline public-packs.zip snapshot is included. Editable Figma output needs Figma editing access. The skill also supports explicit code-only requests.

Use $roblox-thumbnails or $roblox-ui-packs in a subsequent turn from this project. Generation can use an available image tool. The optional bundled Gemini generator requires a locally configured API key.

Upstream update checks do not install changes automatically. Preserve local edits and review new versions before replacing a skill.

On Windows, use python -X utf8 for the helper scripts because catalog game titles contain Unicode and emoji. Verified offline catalog listing returns 99 games.
