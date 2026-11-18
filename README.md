# Zed chain

Choose which zeds start a chain and what spawns when each member dies. The
default route is **Clot → Gorefast → Bloat → Scrake → Fleshpound**. Up to eight
routes can run together. An optional overhead flare follows each chain member.
Successors use the same ground position and the server's seasonal variants.
Enable **Broods** to let selected zeds give birth on death. A Bloat can drop
ordinary Clots, or each Clot can continue its parent's chain. Chains and broods
can run independently. Stock clients need no download.

## Install

1. [Compile the package](DEVELOPMENT.md), then stop the server and copy
   `KFExtZedChain.u` and `KFExtZedChain.ucl` to its `System/` directory.
2. Optionally copy [the example INI](KFExtZedChain.ini.example) to `System/KFExtZedChain.ini`.
   Preserve an existing INI when upgrading.
3. Add `KFExtZedChain.ZedChain` to the startup URL's comma-separated `Mutator`
   list, then start the server.

```text
KF-WestLondon?game=KFMod.KFGameType?Mutator=KFExtZedChain.ZedChain
```

Do not add it to `ServerPackages`. No native extension or other mod is required;
stock progression restrictions still apply on stock servers. Remove its startup
entry and restart to uninstall. When switching from standalone PregnantBloats,
remove its mutator from startup and map-vote settings before enabling broods
here. Configure broods in ZedChain's own INI or WebAdmin.

## Configure

Open the **Zed chain** sections in stock WebAdmin or ModernAdmin.

| Section | Controls | Defaults |
| --- | --- | --- |
| Activation | Chain switch, chance per eligible zed, player kill requirement, overhead flare, chain slot count | On, 1%, player kills, flare off, 2 slots |
| Wave requirements | Base minimum wave; difficulty offsets | Wave 7; +2 / +1 / 0 / −1 / −2 from Beginner to Hell on Earth |
| Population limits | Starters per pack; active chains; starters per wave | 1; unlimited; unlimited |
| Broods | Parent and offspring families, selection timing, child routes and birth limits | Off. When enabled, player-killed Bloats have a 10% chance from wave 3 to spawn up to 10 ordinary Clots. |
| Chain 1–8 | Enable this chain, starting zed, up to four successors | Chain 1 enabled. Chain 2 is a disabled Gorefast → Siren example. |

For **Clot → Fleshpound** and **Gorefast → Siren**, set Chain 1's first successor
to Fleshpound and its second to **End chain**, then enable Chain 2. Check
**Show flare above chain zeds** under Activation to mark both routes during play.
Each starter gets one chance roll, even when several enabled routes match.

The default earliest waves are **9 / 8 / 7 / 6 / 5** by difficulty. Boss waves
cannot start chains. Standard survival squad spawning is required.

[Configuration and spawn rules](docs/CONFIGURATION.md) ·
[Brood settings and branching example](docs/BROODS.md) ·
[Build instructions](DEVELOPMENT.md) ·
[GPL-3.0-only](LICENSE)
