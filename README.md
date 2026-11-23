# CJS Animal Collectors

Single-player mod for Project Zomboid 42.22. Build the machines under Farming
inside a designated animal zone. Right-click the collector to run its catch-up.
One machine of each type can operate per zone.

| Machine | Output |
| --- | --- |
| Milk Collector | A 40 L tank of milk drawn from the animals. Opening fills the tank and brings up the vanilla fluid transfer panel. Milk from different species in one tank mixes. Any new milk above the tank's capacity is lost. |
| Egg Collector | Unfertilized eggs, including from birds inside a hutch. |
| Wool Collector | Raw wool. |
| Feather and Manure Collector | Feathers and manure at the animals' expected drop rates. |
| Carcass Freezer | Whole young animal carcasses in a normal freezer inventory. Open the Neat controls, enable **Butchering**, then use **Restock freezer** to move recorded output into storage. The freezer stops adding carcasses at 32 items or the vanilla 100-weight limit. It needs electricity to keep its contents frozen. |

The first production sample is taken at construction. For new animals or a new
zone, the first opening establishes a baseline. Later openings calculate the
elapsed game time at half the estimated manual rate and retain fractional yield
for solid goods. Each Husbandry level adds 2 percentage points to the opener's
efficiency, from 50% at level 0 to 70% at level 10.

Butchering mode defaults to off. When enabled, the freezer redirects the
zone's actual vanilla livestock births and eggs that hatch on the ground,
in hutches, or in stationary containers to carcass output. More females can contribute more births if
vanilla breeding succeeds. The mod uses vanilla litter sizes and incubation.
Pregnancies, fertility, and lactation still follow the game. When the pen is
unloaded, outcomes queue when the game next processes the birth or hatch. Turning the
mode off or removing the freezer restores live births. Eggs carried by a player or vehicle follow their usual behavior. The mode is saved per zone, and the
freezer's restock action pays the operator's normal collection efficiency
from the recorded offspring.

ZombieBuddy and NeatUI Framework are required. Approve the collector's Java
module at startup to enable butchering and automatic milking.

The milk collector drains real udders during vanilla's hourly milk update,
including when the game catches up an unloaded pen. It keeps the regular
Husbandry share, discards overflow, and resets the same time-since-milking
clock that the manual action uses. Milk drained by the machine is gone from
the udder. The collector skips mothers with nursing young. Open an existing
collector once after upgrading to start automatic milking and attach a tank
if it does not already have one.

Eggs, wool, feathers and manure use an estimate based on the animals present at
each opening and have their own vanilla harvesting paths.

The collectors use no periodic scans. The freezer intercepts the native
birth and hatch calls and creates at most eight carcasses per restock. The
other solid collectors deliver up to 32 items per interaction.
