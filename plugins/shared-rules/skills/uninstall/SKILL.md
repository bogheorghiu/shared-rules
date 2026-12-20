---
name: uninstall
description: Use when the user wants to uninstall the shared-rules plugin or stop using its rules. Removes the rule files they never changed and asks what to do with the ones they edited, before they uninstall the plugin.
disable-model-invocation: true
---

# Remove the shared-rules rules before uninstalling

Claude Code runs nothing when a plugin is uninstalled, and the rules live in the user's
rules folder, outside what uninstalling deletes. So the rules would keep loading after the
plugin is gone unless they are removed first. Files the user changed or added are theirs,
so only they decide what happens to those.

1. Run this and read what it prints. It changes nothing:

   ```
   CLAUDE_PLUGIN_DATA="${CLAUDE_PLUGIN_DATA}" bash "${CLAUDE_PLUGIN_ROOT}/hooks/sync-rules.sh" uninstall
   ```

2. If it lists files the user changed or added, show them that list and the choices it
   prints (leave them, move them to a backup folder, or delete them). Wait for their
   answer; do not choose for them.
3. Run the `uninstall remove ...` command it printed for their answer, and tell them
   what it reports.
4. Tell them the last step is theirs: `/plugin uninstall shared-rules@claude-rules`. If
   the plugin stays installed, the next session installs the rules again.
