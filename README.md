# Robn's Channel Keeper

<img src="Media/Logo.png" alt="Robn's Channel Keeper logo" width="120">

Robn's Channel Keeper is a WoW Forever (interface 16001) addon that remembers the numbered chat channels you prefer across characters, logins and zone changes.

## Screenshot

![Channel Keeper showing saved channel order, current channel numbers, automatic restoration, and membership controls](Screenshots/channel-manager.png)

Keep your preferred channel numbers in order and manage membership from one window.

## Getting started

Extract the release ZIP so that the `ChannelKeeper` folder is inside `World of Warcraft/_forever_/Interface/AddOns`. Enable it in the game's addon list, then select **Options > AddOns > Robn's Channel Keeper > Open Channel Keeper**, choose its icon in the addon compartment, or type `/channelkeeper` or `/chkeep` to open the manager.

The initial preferences are:

| Preferred number | Channel |
| --- | --- |
| `/1` | General |
| `/2` | LocalDefense |
| `/3` | Trade |
| `/4` | LookingForGroup |

The manager shows each saved channel's preferred number, its current number and availability.

- **Up**, **Down** change the saved number and apply the new order immediately.
- **Add & Join** remembers a channel by name and requests membership. Enter an optional password for a password-protected channel. Passwords are never saved.
- **Join**, **Leave** change channel membership. Leaving keeps the saved slot available for future use. **Forget** removes the preference and shifts later slots up.
- **Pin** adds an already joined channel to the saved order. Channels joined by other addons appear below the preferences and are moved behind them when possible.
- **Automatically restore saved channel numbers** reapplies the order when logging in, changing areas, joining or leaving channels, or when another addon changes their order. **Apply Now** restores it on demand. `/chkeep apply` does the same without opening the window.

The saved order is shared by your characters. Channel membership is managed using the current character's normal WoW channels. If a channel is not joined, click **Join** when available. The addon does not automatically join or leave channels. Trade and other area-dependent channels may be unavailable until you enter the appropriate area. ChannelKeeper reserves their preferred slot and uses the game's swap API to place existing channels in their assigned numbers. If the game refuses a swap, the window shows the actual number and reports that the order could not be fully restored. Try **Apply Now** after the channel becomes available.

ChannelKeeper uses the game's `GetChannelList`, `C_ChatInfo.GetChannelInfoFromIdentifier`, `C_ChatInfo.SwapChatChannelsByChannelIndex`, and normal join/leave APIs. Reordering does not require leaving or rejoining a channel. There are no library dependencies.

## Development

Run `tests/smoke.lua` from the addon directory with Lua 5.1. The test simulates channel changes, availability, failed swaps, membership commands and in-game window construction.

See [CHANGELOG.md](CHANGELOG.md) for release history. The release archive contains the addon TOC, Lua files, in-game logo and license. The versioned release workflow builds the install ZIP.

## License

Robn's Channel Keeper is released under the [MIT License](LICENSE). World of Warcraft is a trademark of Blizzard Entertainment.

## Releasing updates

Update the TOC `Version` and add a matching new section at the top of `CHANGELOG.md`. Commit and push the changes to `main`, then create and push an annotated `vX.Y.Z` tag using the same version. For example, for a new version `X.Y.Z`:

```sh
git push origin main
git tag -a vX.Y.Z -m "Release X.Y.Z"
git push origin vX.Y.Z
```

The [Build and release workflow](https://github.com/TLindenIII/robns-channel-keeper/actions) packages the TOC-listed files and `tools/release-files.txt`, then runs the Lua 5.1 smoke tests against the extracted ZIP. A matching version tag publishes that validated ZIP to GitHub Releases and the CurseForge project identified in the TOC. CurseForge receives the same archive, current changelog and exact Forever game version from the TOC, with automatic publication upon moderator approval. Pushes to `main` build and test. A manual workflow run on `main` also verifies the CurseForge API connection.

The repository needs an Actions secret named `CF_API_TOKEN`. If an upload fails after a CurseForge attempt has been recorded, check the author dashboard before rerunning. The release includes `curseforge-upload.json` with the accepted CurseForge file ID when successful. If a pending `curseforge-attempt.json` exists with no receipt, confirm whether CurseForge received the file before removing the pending marker and retrying.
