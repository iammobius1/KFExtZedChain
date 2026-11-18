# ZedChain

Replace a killed zed with the next member of a chain, a brood of offspring, or both. Newborns can stay ordinary, start their own route, or inherit their parent's remaining stages. Stock KF1 clients need no download.

| Mechanic | Fresh install |
| --- | --- |
| **Chains** | On. From wave 7 on Hard, each eligible Clot has a 1% chance to start **Clot → Gorefast → Bloat → Scrake → Fleshpound**. At most one starter per pack. |
| **Broods** | Off. When enabled, a player-killed Bloat has a 10% chance from wave 3 to spawn up to 10 ordinary Clots on nearby safe ground. |

## Configure

In stock WebAdmin or ModernAdmin, **Zed chain - Activation** controls chains and the overhead flare. Define up to eight routes in the numbered **Chain** sections. **Zed chain - Broods** has its own enable switch.

For example, a chained Bloat can split into two Clots. Kill either Clot to spawn a Scrake, then kill that Scrake to spawn a Fleshpound. [Set up this branching brood](docs/BROODS.md) · [Configure routes and wave limits](docs/CONFIGURATION.md)

## Install or switch from PregnantBloats

1. [Build with the KF1 SDK](DEVELOPMENT.md). Stop the server and copy `KFExtZedChain.u` and `KFExtZedChain.ucl` into `System/`.
2. Add `KFExtZedChain.ZedChain` to the startup URL's `?Mutator=` list and any map-vote profiles that should run it. Leave it out of `ServerPackages`.
3. If replacing standalone PregnantBloats, remove `KFExtPregnantBloats.PregnantBloats` from both lists. Start the server. To restore births, enable **Broods** and re-enter your settings in WebAdmin.

[Example INI](KFExtZedChain.ini.example) · [GPL-3.0-only](LICENSE)
