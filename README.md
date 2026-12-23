# Robn's Channel Keeper

<img src="Media/Logo.png" alt="Robn's Channel Keeper logo" width="120">

Robn's Channel Keeper is a WoW Forever (interface 16001) addon that remembers the numbered chat channels you prefer across characters, logins and zone changes.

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

See [CHANGELOG.md](CHANGELOG.md) for release history. The release archive contains the addon TOC, Lua files, in-game logo and license. `.pkgmeta` configures the BigWigs packager for future releases.

## License

Robn's Channel Keeper is released under the [MIT License](LICENSE). World of Warcraft is a trademark of Blizzard Entertainment.
