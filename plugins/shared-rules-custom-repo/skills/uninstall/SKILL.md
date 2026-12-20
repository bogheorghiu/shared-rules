---
name: uninstall
description: Use when the user wants to uninstall the shared-rules-custom-repo add-on or stop loading their repo's rules. Removes the add-on's copy of their repo's rules and asks what to do with files changed or added outside the repo, before they uninstall the add-on.
disable-model-invocation: true
---

# Remove the add-on's rules before uninstalling it

Claude Code runs nothing when a plugin is uninstalled, and the add-on's copy of the
user's repo lives in their rules folder, outside what uninstalling deletes. So those rules
would keep loading after the add-on is gone unless they are removed first. Files changed
or added there are not in the user's repo, so only they decide what happens to those.

1. Run this and read what it prints. It changes nothing:

   ```
   CLAUDE_PLUGIN_DATA="${CLAUDE_PLUGIN_DATA}" bash "${CLAUDE_PLUGIN_ROOT}/hooks/sync-repo.sh" uninstall
   ```

2. If it lists files changed or added outside the repo, show them that list and the
   choices it prints (leave them, move them to a backup folder, or delete them). Wait for
   their answer; do not choose for them.
3. Run the `uninstall remove ...` command it printed for their answer, and tell them
   what it reports, including any note about the bundled shared-rules set.
4. Tell them the last step is theirs: `/plugin uninstall shared-rules-custom-repo@claude-rules`.
   If the add-on stays installed, the next session copies their repo's rules again.
