# ZedChain

Replace a killed zed with the next member of a chain, a brood of offspring, or both. Newborns can stay ordinary, start their own route, or inherit their parent's remaining stages. Stock KF1 clients need no download.

## Fresh-install defaults

These defaults apply the first time the mutator loads without a saved `System/KFExtZedChain.ini`. On an existing server, you can check or change each switch independently in WebAdmin.

| Mechanic | Fresh-install state | Behavior with default settings |
| --- | --- | --- |
| **Chains** | **Enabled by default** | From wave 7 on Hard, each eligible Clot has a 1% chance to start **Clot → Gorefast → Bloat → Scrake → Fleshpound**. At most one starter per pack. When a player kills a chain member, the next stage spawns at the corpse if it fits. |
| **Broods** | **Disabled by default** | Once enabled, a player-killed Bloat has a 10% chance from wave 3 to spawn up to 10 ordinary Clots on nearby safe ground. The limits are three successful births per wave and 30 living offspring. |

## Configure

In WebAdmin, **Zed chain - Activation → Enable chains** controls chains. Overhead markers start off. Enable **Show marker above chain zeds** and choose the trader arrow, soft flare, or smoke and sparks. To compare them in game, enter `mutate chainmarker arrow`, `mutate chainmarker flare`, or `mutate chainmarker sparks` in the console. Each preview lasts six seconds and is visible only to you.

The numbered **Chain** sections define up to eight routes. Chain 2 comes prefilled with **Gorefast → Siren** and starts disabled. Enabling it gives Gorefasts their own chance to start that route.

**To split a chained Bloat into two Clots**, enable **Zed chain - Broods → Enable broods**. Choose **Chain members only**, set birth chance to **100%** and both offspring counts to **2**. Choose **Inherit remaining stages** and clear **Keep the parent's normal successor**. With the default chain, killing either newborn Clot now produces its own Scrake, then its own Fleshpound. The trader opens after the wave's remaining zeds are dead. [Brood limits and generation rules](docs/BROODS.md) · [Routes and difficulty offsets](docs/CONFIGURATION.md)

## Install

1. [Build with the KF1 SDK](DEVELOPMENT.md). Stop the server and copy `KFExtZedChain.u` and `KFExtZedChain.ucl` into `System/`.
2. Add `KFExtZedChain.ZedChain` to the startup URL's `?Mutator=` list and any map-vote profiles that should run it. Leave it out of `ServerPackages`.
3. Start the server. To enable spawn-on-death groups, turn on **Broods** in WebAdmin.

[Example INI](KFExtZedChain.ini.example) · [GPL-3.0-only](LICENSE)
