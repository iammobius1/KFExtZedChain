# Broods

Open **Zed chain - Broods** in WebAdmin or ModernAdmin. All brood settings
share one section, `[KFExtZedChain.Broods]`. Enable broods here. To run broods
alone, turn off **Enable chains** under **Activation**.

| Setting | Default | What changes |
| --- | --- | --- |
| Parent families / offspring type | Bloat / Clot | Select any of the nine regular families as parents and one family for all offspring. Seasonal variants count. |
| Eligible parents | Any | Select all eligible parents, only active chain members, or only unchained zeds. |
| Birth chance / roll when the parent spawns | 10% / off | Roll at death by default. Spawn mode rolls once after chain membership is decided, including for successors and newborns. Changing chance later preserves a recorded win or loss. |
| First eligible wave / require a player kill | 3 / on | Checked at death. Births require an active combat wave. With player kills disabled, an uncredited death can deliver a brood. |
| Minimum / maximum zeds per birth | 10 / 10 | Inclusive random count, each 0–32. A cramped floor or a population cap can reduce that count. |
| Spawn radius | 256 world units | 80–512 from the corpse. Each child needs supported, reachable, hazard-free ground and enough clearance for its family. |
| Birth limit per wave / living offspring limit | 3 / 30 | Only a birth that places a child spends the wave budget. Zero births per wave means unlimited. Zero living offspring prevents births. A living offspring's chain successor continues to count. |
| Maximum brood generations | 1 | An original parent can give birth. At 2 its children can also give birth. Chain succession preserves depth. Zero prevents births. |
| Newborn routes | Ordinary offspring | **Start a matching route** uses an enabled route beginning with the child's family. **Inherit remaining stages** gives each selected child a copy of the parent's remaining route. |
| Chance per child to chain / maximum chained children | 100% / 32 | A separate roll per placed child, subject to this brood's limit and the shared active-chain cap. Unselected children remain ordinary. Natural starter chance and per-pack/per-wave starter quotas apply only to natural starters. |
| Keep the parent's normal successor | On | Advance the original chain alongside the brood. Turn off to replace the normal successor with the brood. If zero children fit, the normal successor still gets its usual placement attempt. |
| Run other mutators' spawn checks | Off | Enable to pass newborns through the standard spawn hooks. Other mutators can reject them. Death and damage hooks remain available either way. |

### Example: a Bloat splits its chain

Use the default **Clot → Gorefast → Bloat → Scrake → Fleshpound** route.
In **Broods**, enable births, choose **Chain members only**, set birth chance
to **100%**, and set both offspring counts to **2**. Choose **Inherit remaining
stages**, and clear **Keep the parent's normal successor**.

Killing the chained Bloat now produces two Clots where space allows. Each Clot's
death produces its own Scrake, then its own Fleshpound. An ordinary Bloat
produces nothing with this scope. To give ordinary Bloats a chance as well,
select **Any eligible zed** and **Start a matching route**. Their newborn
Clots can then start the Clot route. Raise **Maximum brood generations** to
2 to allow the next generation of Bloats to give birth too.

The brood's player-kill rule and the chain's player-kill rule are independent.
Inheritance requires a parent whose chain could advance on that death.
A fresh child route requires the chain's minimum wave. The game still waits
for every living descendant before opening the trader.
