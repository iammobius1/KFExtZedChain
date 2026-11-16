# Zed chain

An independent KF1 dedicated-server mutator. Rare eligible clots become the first
enemy in a succession of stock zeds:

**Clot → Gorefast → Bloat → Scrake → Fleshpound**

Killing each enemy immediately spawns its successor at the same ground position.
The stock monster collection supplies seasonal variants. Only stock zed classes
replicate; clients do not install this mod. It does not depend on either of the
other KFExt mutators or on native extension APIs.

## Install

1. Stop the dedicated server.
2. Extract `System/KFExtZedChain.u` and `System/KFExtZedChain.ucl` into its `System/`
   directory. With an overlay installation, place them in that instance's writable
   layer. No particular container layout is required.
3. Optionally copy `KFExtZedChain.ini.example` to `System/KFExtZedChain.ini`.
4. Add `KFExtZedChain.ZedChain` to the startup URL's `Mutator` list, preserving
   existing entries, for example:

   ```text
   KF-WestLondon?game=KFMod.KFGameType?Mutator=KFExtZedChain.ZedChain
   ```

Do **not** add it to `ServerPackages`. To uninstall, remove the startup mutator
entry and restart; the saved INI can remain for future use.

The package can load on an unpatched server, where stock custom-mutator progression
restrictions still apply. The server extension supplies its separate progression
policy; this mutator does not alter client checks, authentication or VAC.

## Configure

Open the running mutator's **Zed chain - ...** sections in stock WebAdmin or
ModernAdmin: Activation, Wave requirements, Population limits and Spawn chain.
Wave requirements lists the base wave followed by Beginner, Normal, Hard,
Suicidal and Hell on Earth offsets. Chain slots stay in execution order.
Each section saves independently through stock PlayInfo; INI keys/defaults
are unchanged. ModernAdmin needs no plugin-specific code. The matching
`.ucl` registers the mutator for the stock configuration discovery path.

| Setting | Default | Meaning |
|---|---:|---|
| Enabled | Yes | Allow starters and successor spawns. |
| Starter chance (%) | 1 | Independent roll per eligible clot, subject to caps. |
| Base minimum wave | 7 | Displayed wave number; first combat wave is 1. |
| Beginner / Easy offset | +2 | Default earliest wave: 9. |
| Normal offset | +1 | Default earliest wave: 8. |
| Hard offset | 0 | Default earliest wave: 7. |
| Suicidal offset | −1 | Default earliest wave: 6. |
| Hell on Earth offset | −2 | Default earliest wave: 5. |
| Maximum starters per pack | 1 | `0` means unlimited. Partial-spawn retries retain the cap. |
| Maximum active chains | 0 | Optional simultaneous-chain cap; `0` is unlimited. |
| Maximum starters per wave | 0 | Optional wave budget; `0` is unlimited. |
| Require player-attributed kills | Yes | Environmental deaths and cleanup end the chain. |
| After clot / Then spawn 2–4 | Gorefast, Bloat, Scrake, Fleshpound | Ordered successor dropdowns. |

The required wave is `max(1, base + difficulty offset)`. A threshold beyond the
match's combat waves means no starters on that difficulty. Boss waves are excluded.
At a 1% chance, not every pack gets a starter; a cap limits successful rolls rather
than guaranteeing one. A successor clot never rolls again: it follows only its
saved finite sequence.

Each successor dropdown offers the nine stock non-boss zed types and **End chain**.
The first End ignores all later slots. For example, `Bloat, Siren, End, Fleshpound`
means Clot → Bloat → Siren. A blank or unknown type in a manually edited INI also
ends the chain at that slot.

WebAdmin saves apply during play. Chance, wave gates and caps affect future
starters. Existing chains retain their selected sequence and monster classes.
Enabled and player-kill-only are read on subsequent deaths. Lowering a cap does
not remove existing chains. Already counted starters remain in the current pack
and wave budgets. Manually editing an INI on disk requires restarting the server;
the file is not watched.
If you disable and then re-enable before a tracked zed dies, its saved chain can
continue. A death while disabled ends that chain.

## Spawn behavior and limits

- Replacements use normal stock health, damage, AI, cash and kill accounting.
  This mod adds enemies; it does not multiply their rewards or replace their AI.
- The successor is spawned during the death callback, before the next wave-end
  check. Live-monster and wave-spawn counts include the new enemy.
- "Same location" preserves the ground position: the new cylinder's center is
  raised/lowered for its different height. If that position cannot fit the new
  enemy, the chain ends and a `KFEXT_CHAIN blocked successor` message is logged.
  It does not relocate the enemy elsewhere, loop indefinitely or leave a phantom
  live-monster count.
- Pack identity uses the stock survival spawner's wave, squad cycle, remaining
  squad-list length and special-squad state. Retries in another spawn volume stay
  in the same pack. Objective-mode/custom spawners are not supported by this
  detector; arbitrary custom spawn logic has no universal stock pack identifier.
- Chance applies to clots spawned through that pending stock squad in its spawn
  volume, not to pre-existing enemies when the mod is enabled mid-wave.
- Existing server-side death effects can interact with successors, including
  splash damage. Their combined behavior needs testing for the chosen mod set.

The active-chain and per-wave limits are useful extra controls for difficulty
and load. Further possible settings include successor health/reward multipliers
or a warning effect, but those are deliberately not bundled into this behavior.

## Build


Build commands below run from the companion `kf1-server-extension` repository
root, with this independent checkout at `mods/KFExtZedChain`. See
[development instructions](DEVELOPMENT.md) for checkout layout and Git workflow.

Use an owned KF1 SDK matching the supported packages:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/compile-script.ps1 -SdkDirectory PATH_TO_KF1_SDK -Package KFExtZedChain -SourceDirectory mods/KFExtZedChain
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/package-mods.ps1 -Package KFExtZedChain
```

The script compiles in a disposable SDK copy; it does not change the installed
game. Output: `build/mods/KFExtZedChain.zip`. The compiled UnrealScript package is
used by both Linux and Windows dedicated servers. The supplied build helper uses
the Windows SDK compiler; Linux runtime execution is tested separately.

## License

This mod's original source code and documentation are licensed under
**GPL-3.0-only**. See [LICENSE](LICENSE) for the full license text.
