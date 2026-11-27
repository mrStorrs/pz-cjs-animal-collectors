# CJS Animal Collectors

Single-player mod for Project Zomboid 42.22. Build the machines under Farming
inside a designated animal zone. Right-click the collector to run its catch-up.
One machine of each type can operate per zone.

| Machine | Output |
| --- | --- |
| Milk Collector | A 40 L tank of milk drawn from the animals. Opening fills the tank and brings up the vanilla fluid transfer panel. Milk from different species in one tank mixes. Any new milk above the tank's capacity is lost. |
| Egg Collector | Unfertilized eggs, including from birds inside a hutch. |
| Wool Collector | Raw wool. |
| Feather and Manure Collector | Estimated feather output and a share of the manure produced in its zone. |
| Meat Collector | Full-grown animal carcasses in a freezer. Enable **Butchering** in the Neat controls and use **Restock freezer** when animals reach full size. The freezer needs power to keep carcasses frozen. It holds up to 32 items or 100 weight, with room for one oversized carcass when empty. |

The first production sample is taken at construction. For new animals or a new
zone, the first opening establishes a baseline. Later openings calculate the
elapsed game time and retain fractional yield for solid goods. Feathers start
at 75% of the estimated manual yield. Other outputs start at 50%. Each Husbandry
level adds 2 percentage points, reaching 95% for feathers and 70% for other
outputs at level 10.

Butchering mode defaults to off. When enabled, the Meat Collector diverts the
zone's vanilla births and eligible hatches to saved growth batches. More females
can contribute more offspring if breeding succeeds. The growth timer uses each
species' base juvenile and adult growth durations, assuming healthy growth.
The collector uses each species' female adult form to keep one yield pool per breed.
Restocking credits adults at the operator's current collection efficiency.
Growth time elapses while the pen is unloaded, starting when the game processes
the birth or hatch. Turning Butchering off restores live births and lets existing
batches finish. Removing the collector clears its queued batches. Eggs carried
by a player or vehicle follow their usual behavior.

Old recorded births without timestamps start growing on the first restock after
updating. Previously earned carcass credit redeems as adults. Carcasses already
placed in the freezer retain their original age and size.

ZombieBuddy and NeatUI Framework are required. Approve the collector's Java
module at startup to enable butchering, automatic milking, and manure collection.

The milk collector drains real udders during vanilla's hourly milk update,
including when the game catches up an unloaded pen. It keeps the regular
Husbandry share, discards overflow, and resets the same time-since-milking
clock that the manual action uses. Milk drained by the machine is gone from
the udder. The collector skips mothers with nursing young. Open an existing
collector once after upgrading to start automatic milking and attach a tank
if it does not already have one.

The manure collector catches future natural manure drops in its own zone,
including during the game's unloaded-pen catch-up. Opening credits the usual
50–70% share to the collector and retains fractions between openings. The
rest is discarded. Open an existing collector once after upgrading to
register it. Manure already on the ground can still be picked up manually.

Eggs, wool and feathers use an estimate based on the animals present at each
opening and have their own vanilla harvesting paths.

The collectors use no periodic scans. The freezer intercepts the native
birth and hatch calls and creates at most eight carcasses per restock. The
other solid collectors deliver up to 32 items per interaction.
