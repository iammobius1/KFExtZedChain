# Zed chain configuration

[Install](../README.md)

WebAdmin exposes Activation, Wave requirements, Population
limits, [Broods](BROODS.md) and one page per configured chain. Each page saves independently.

## Settings

| Setting | Default | Meaning |
| --- | --- | --- |
| Enable chains | Yes | Allow new starters, child routes and successor spawns. Broods have their own switch. |
| Starter chance | 1% | One roll per eligible zed. Matching enabled routes share that chance and all population limits. |
| Number of chain slots | 2 | 1–8. Save and refresh the configuration menu to see newly exposed pages. |
| Show marker above chain zeds | Off | A harmless marker follows each living chain member, including the last one. Existing INIs use the same `bShowFlare` switch. |
| Chain marker style | Trader arrow (3D) | Trader arrow (`MarkerStyle=0`), soft flare (`1`), or a puff of smoke and sparks every second (`2`). The stock particle effect draws sparks at High effects detail. Saving updates active chains within one second. |
| Base minimum wave | 7 | Displayed wave number; the first combat wave is 1. |
| Beginner / Normal / Hard / Suicidal / Hell on Earth offsets | +2 / +1 / 0 / −1 / −2 | Added to the base wave. |
| Maximum starters per pack | 1 | Zero means unlimited; partial-spawn retries retain the cap. |
| Maximum active chains | 0 | Simultaneous-chain cap; zero means unlimited. |
| Maximum starters per wave | 0 | Wave budget; zero means unlimited. |
| Require player-attributed kills | Yes | Environment deaths and cleanup end the chain. |
| Enable this chain | Chain 1 only | Switch each route on or off independently. |
| Starting zed | Clot in chain 1, Gorefast in chain 2 | Any of the nine stock non-boss families, including seasonal variants. |
| Four successor slots | Chain 1 uses Gorefast, Bloat, Scrake, Fleshpound | First to fourth successor in order. Chain 2 starts with Siren. |

To compare the styles in your game, face an open space and enter `mutate chainmarker arrow`, `mutate chainmarker flare`, or `mutate chainmarker sparks`. Each preview lasts six seconds and is visible only to you, even with chain markers switched off. Doorways and ceilings can hide world markers.

Required wave: `max(1, base + difficulty offset)`. A requirement beyond the
match's combat waves prevents starters on that difficulty. Boss waves are excluded.
Caps limit successful rolls; they do not guarantee a starter in every pack.

## Editing the chain

Choose a starting family. Each successor dropdown offers the same nine families
and **End chain**. The first End ignores every later slot.

| Starting zed and successor settings | Result |
| --- | --- |
| Clot / Fleshpound, End | Clot → Fleshpound |
| Gorefast / Siren, End | Gorefast → Siren |
| Clot / Clot, Gorefast, End | Clot → Clot → Gorefast. A successor never rolls for another chain. |

If several enabled routes use the same starting family, each valid matching
route is equally likely. A blank or unknown starter or first successor makes a
route ineligible. An unknown later successor ends the route at that slot.

On upgrade the original `[KFExtZedChain.Rules]` section supplies chain 1,
including custom `Stage1` through `Stage4`. Additional routes use
`[KFExtZedChain.Chain2]` through `[KFExtZedChain.Chain8]`.

## When changes apply

| Change | Effect |
| --- | --- |
| Chance, wave gates, caps | Future starters. Existing starters remain counted in pack/wave budgets. |
| Successor sequence | New chains. Existing chains retain their sequence and monster classes. |
| Enabled / require player kill | Subsequent deaths, including those in existing chains. |
| Per-chain switch / number of slots | A disabled or hidden route cannot start or advance. Its settings are retained. |
| Show marker / marker style | Existing chains update within one second. The old marker is removed on death and the successor gets its own marker. |
| Lower a cap | Prevents additional starters as needed; does not remove existing chains. |
| Disable, then re-enable before a tracked zed dies | Its saved chain can continue. A death while disabled ends it. |
| Edit INI on disk | Restart required; the file is not watched. |

## Spawn behavior

- Successors use stock health, AI, damage, cash and kill accounting. They add
  enemies rather than multiplying rewards.
- Spawning occurs in the death callback before the next wave-end check.
  Live-monster and wave-spawn counts include the successor.
- The ground position is preserved, with the center adjusted for the new zed's
  height. If it cannot fit, the chain ends and logs `KFEXT_CHAIN blocked successor`.
  It does not relocate the zed or leave a phantom live-monster count.
- Pack identity follows the stock survival spawner's wave, squad cycle, remaining
  squad-list length and special-squad state. Retries in another volume keep the
  same pack budget.
- Starters must come from that pending stock squad in its spawn volume. Enabling
  mid-wave does not nominate existing enemies. Objective/custom spawners are
  outside this detector's supported paths.
- Other death effects can hit a newly spawned successor. Test combinations such
  as chained explosions with the mods you intend to run.
