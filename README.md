# CJS Animal Collectors

Project Zomboid 42.22 single-player mod. In the Farming build category, place
a Milk Collector, Egg Collector, or Wool Collector inside a designated animal
zone. Right-click the collector and select **Open** to collect its output.
Bring a suitable empty or partially filled vessel for milk. Eggs and wool
go into your inventory. Anything you cannot carry stays available for later.

The first sample starts when the collector is built. For new animals or a new
zone, the first opening starts their production. Later openings use the
elapsed game time and credit half of the estimated manual yield. The milk
and wool rates come from each animal. Eggs use the animal's laying rate and
clutch limit during its laying season when applicable. The collector stores
fractional yield and splits different products by their vanilla item or fluid.
Eggs collected here are unfertilized.

Collectors estimate the time between observations using animals still in that
zone. They can't reconstruct when an animal temporarily left or its production
changed while nobody was there. Stock already accrued belongs to the machine.
Only one collector of each type can run per zone. A spare can take over once
the original has been removed and its tile has loaded.

Collectors calculate their own yield. Vanilla animal simulation and manual
harvesting still run separately. The milk collector leaves the udder alone
and follows the vanilla dry-up timer. Keep animals fed and watered so they
stay productive. Collectors do not produce meat, manure, or feathers.

The mod does no work on game ticks or chunk loads. It reads only the local
zone's animal roster when built or opened. Each opening delivers at most
32 solid items or fills one compatible vessel for each available milk type.
