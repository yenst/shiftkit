# Shiftkit for WoW Forever

Open with **/shiftkit** or the teal chameleon on the minimap. Use **/shiftkit minimap show** or **/shiftkit minimap hide**. DaylightUI can group the button in its minimap drawer. The profile browser and talent tab follow Daylight's font and accent, and the window uses its shell and panel colors. With Daylight off, Shiftkit supports EllesmereUI third-party skins or its own thin borders and clipped corners. Profiles live in ShiftkitDB for the current character.

1. Arrange your action bars outside combat. Choose **New profile**, enter a name and click the icon to browse. Your current action icons appear before the full macro catalog. Scroll or use the arrows.
2. Optionally select an existing WoW equipment set and check **Include talent build** before saving.
3. Search by name and select a profile. **Edit** keeps the saved bars. **Update snapshot** replaces bars and any included talent build from the current character.
4. **Load profile** restores action slots, including blanks. **Undo bars** restores the last pre-load bar snapshot only. Gear and talent changes persist.

Choose **Profiles** in Talents to browse inline. Click Profiles again, Primary or Secondary to return to the talent trees. Staging a build returns to the native review screen automatically. The minimap and **/shiftkit** open the standalone browser. Each profile shows its saved talent ranks and its action slots by page. Hover an icon for details. Previously captured bars may lack some icon textures until updated.

After a manual reset, **Stage talents** prepares compatible ranks in Forever. Review the build in Talents and press **Apply Changes** within 60 seconds. Shiftkit verifies the active build before restoring bars and gear. Discarding changes, changing spec or entering combat cancels the pending load. Check for pending points if the timer expires. **Skip talents** leaves talents alone. Shiftkit never unlearns points.

The snapshot covers 156 slots on pages 1–10 and 13–15. It excludes keybindings, bar positioning, temporary vehicle pages and the separate pet bar. Macros must already exist and have unique names. Missing or unsupported actions can leave slots unchanged. Relink renamed equipment sets. Other add-ons that synchronize bars between specializations may propagate changes.

## Local checks

Run each file in tests/ with lua5.1 from this directory. The tests mock the client. Verify real pickups, gear swapping and talent learning in Forever before relying on them.

## Releases

Set the version in Shiftkit.toc, update CHANGELOG.md, and push the matching tag (for example, `v0.3.0`). GitHub Actions runs the Lua tests before packaging for GitHub Releases and CurseForge project 1897726. The release job reads the repository secret `CF_API_KEY`.
