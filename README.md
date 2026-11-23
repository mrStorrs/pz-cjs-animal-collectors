# CJS Animal Collectors

Single-player mod for Project Zomboid 42.22. Build the machines under Farming
inside a designated animal zone. Right-click the collector to run its catch-up.
One machine of each type can operate per zone.

| Machine | Output |
| --- | --- |
| Milk Collector | A 40 L tank of native milk. Opening fills the tank and brings up the vanilla fluid transfer panel. Milk from different species in one tank mixes. Any new milk above the tank's capacity is lost. |
| Egg Collector | Unfertilized eggs, including from birds inside a hutch. |
| Wool Collector | Raw wool. |
| Feather and Manure Collector | Feathers and manure at the animals' expected drop rates. |
| Carcass Freezer | Whole young animal carcasses in a normal freezer inventory. Use **Restock carcass freezer** to calculate output. The freezer stops adding carcasses at 32 items or the vanilla 100-weight limit. It needs electricity to keep its contents frozen. |

The first production sample is taken at construction. For new animals or a new
zone, the first opening establishes a baseline. Later openings calculate the
elapsed game time at half the estimated manual rate and retain fractional yield
for solid goods. Each Husbandry level adds 2 percentage points to the opener's
efficiency, from 50% at level 0 to 70% at level 10.

The freezer counts eligible adult females with a compatible adult male in the
same zone. Each female contributes based on vanilla litter size and gestation
and recovery times, or laying and incubation for birds. It averages seasonal
breeding limits over the year. A new pairing starts with a gestation or hatching
delay. It generates whole juvenile corpses for normal butchering and leaves the
live animals alone. Existing carcasses spoil as usual if the freezer loses power.

The collectors estimate production from the animals present at each opening.
They cannot reconstruct every change between observations. Vanilla harvesting
still works separately. The milk collector leaves udders alone and follows the
vanilla dry-up timer. Existing milk collectors gain a tank the next time they
are opened.

The mod does no work on game ticks or chunk loads. It inspects the local zone
when built or opened and caps delivery at 32 solid items or eight carcass
creation attempts per interaction.
