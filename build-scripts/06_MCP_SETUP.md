# MCP Server Setup (connects Claude directly to Studio)

Once this is set up, Claude can read your game structure, generate meshes,
write scripts, insert models, and control play mode without screenshots.

## Option A: Quick Connect (easiest, 2 minutes)

1. In Studio, open the **Assistant** panel (View > Assistant)
2. Click the **...** (three dots) in the Assistant panel
3. Click **Manage MCP Servers**
4. Toggle **Enable Studio as MCP server** to ON
5. Under **Quick Connect**, you'll see supported clients listed:
   - Claude Desktop
   - Claude Code
   - Cursor
   - VS Code
6. Click **Claude Desktop** (since you have it installed)
7. It auto-configures the connection
8. Restart Claude Desktop
9. Open a new Claude Desktop chat and you should see Roblox Studio tools available

## Option B: Claude Code CLI (if you have it installed)

Run this in your terminal:
```
claude mcp add roblox-studio -- npx -y @anthropic-ai/roblox-studio-mcp
```

Or for the built-in server, in Studio enable the MCP server (steps 1-4 above),
then Claude Code will auto-detect it.

## Option C: Manual JSON Config

If Quick Connect doesn't show your client, manually edit the config.

For Claude Desktop on Windows, the config file is at:
`%APPDATA%\Claude\claude_desktop_config.json`

Which is typically:
`C:\Users\jimmy\AppData\Roaming\Claude\claude_desktop_config.json`

The Studio MCP server uses stdio transport. The Quick Connect button
writes the correct config automatically, so Option A is preferred.

## What MCP Gives You

Once connected, Claude can:
- Read your entire game data model (every Part, Script, Model)
- Write and execute Luau scripts
- Generate meshes using /generate_mesh
- Insert Creator Store assets
- Start and stop playtests
- Take viewport screenshots
- Read the Output log
- Generate materials and textures

## Verification

After setup, in Claude Desktop type:
"List all objects in my Roblox Studio workspace"

If it responds with your game objects (MuseumBuilding, GardenArea, etc.),
the connection is working.
