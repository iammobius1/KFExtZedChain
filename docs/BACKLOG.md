# Backlog

## Broods and branching chains

Fold the PregnantBloats death-spawn mechanic into ZedChain. Chains and broods should each run alone or together. Expose both through stock PlayInfo so stock WebAdmin and ModernAdmin share the same controls. The experimental versions can be reconfigured from scratch. An INI importer or compatibility package is unnecessary.

- Choose parent families, offspring family and count, and whether a brood can come from any eligible parent, a chain member, or an unchained zed.
- Roll once per parent, either at confirmed spawn or at death. Resolve chain membership before a spawn roll. Check kill attribution, wave state, population and safe floor when delivering the brood.
- Give each newborn a configurable chance to start a matching route or inherit the parent’s remaining stages. Ordinary offspring remain available as a third setting. Keep the parent’s own successor optional. If a brood should replace it but no child fits, let the successor attempt its normal spawn.
- Limit chained children per brood, living offspring, births per wave and brood generations. Carry generation depth through newly assigned routes. Keep the natural-squad starter quota independent of births.
- Test both mechanics alone, both roll timings, birth from a chain successor, inherited and fresh routes, crowded placement, multiple simultaneous kills, and a recursive route reaching its limit. Two stock clients should see the full brood and the trader should open after the last descendant dies.
