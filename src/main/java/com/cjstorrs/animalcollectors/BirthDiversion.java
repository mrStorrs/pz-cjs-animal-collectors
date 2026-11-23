package com.cjstorrs.animalcollectors;

import java.lang.invoke.MethodHandles;
import java.lang.invoke.VarHandle;

import se.krka.kahlua.vm.KahluaTable;
import zombie.GameTime;
import zombie.characters.IsoPlayer;
import zombie.characters.animals.IsoAnimal;
import zombie.inventory.types.Food;
import zombie.iso.areas.DesignationZoneAnimal;
import zombie.iso.IsoGridSquare;
import zombie.iso.objects.IsoHutch;
import zombie.network.GameClient;
import zombie.network.GameServer;
import zombie.vehicles.BaseVehicle;
import zombie.world.moddata.GlobalModData;

public final class BirthDiversion {
    private static final String STORE = "CjsAnimalCollectorsBirths";

    private BirthDiversion() {}

    public static boolean divertBirth(IsoAnimal mother) {
        if (GameClient.client || GameServer.server || mother.isWild() || mother.getVehicle() != null) return false;
        var zone = DesignationZoneAnimal.getZone(mother.getXi(), mother.getYi(), mother.getZi());
        if (!record(zone, mother.getAdef().getBabyType(), mother.getBreed().getName())) return false;

        var data = mother.getData();
        data.updateLastPregnancyTime();
        data.setMaleGenome(null);
        data.setFertilized(false);
        if (mother.hasUdder()) {
            data.setCanHaveMilk(true);
            data.updateLastTimeMilked();
        }
        return true;
    }

    public static boolean shouldDivertEgg(Food egg, IsoHutch hutch) {
        if (GameClient.client || GameServer.server) return false;
        int elapsed = egg.getFertilizedTime();
        int due = egg.getTimeToHatch();
        if (elapsed + 1 < due) return false;

        String animalType = egg.getAnimalHatch();
        if (animalType == null || animalType.isEmpty()) return false;
        var worldItem = egg.getWorldItem();
        var container = egg.getContainer();
        IsoGridSquare square;
        if (hutch != null) {
            square = hutch.getSquare();
        } else if (container != null && !"floor".equalsIgnoreCase(container.getType())) {
            var outermost = egg.getOutermostContainer();
            var owner = outermost == null ? null : outermost.getParent();
            if (owner == null || owner instanceof IsoPlayer || owner instanceof BaseVehicle) return false;
            square = owner.getSquare();
        } else {
            if (worldItem == null) return false;
            square = worldItem.getSquare();
        }
        if (square == null) return false;
        if (elapsed < due && ((long) EggClock.LAST_HOUR.get(egg)) == GameTime.getInstance().getHour()) return false;
        var zone = DesignationZoneAnimal.getZone(square.getX(), square.getY(), square.getZ());
        if (!record(zone, animalType, egg.getAnimalHatchBreed())) return false;

        // The hatch loop removes nest eggs when it receives the normal successful result.
        egg.setFertilized(false);
        egg.setFertilizedTime(0);
        if (hutch == null) {
            if (container != null && !"floor".equalsIgnoreCase(container.getType())) {
                container.Remove(egg);
            } else {
                worldItem.removeFromWorld();
                worldItem.removeFromSquare();
            }
        }
        return true;
    }

    private static boolean record(DesignationZoneAnimal zone, String animalType, String breed) {
        if (zone == null || animalType == null || animalType.isEmpty() || breed == null || breed.isEmpty()) return false;
        var zones = GlobalModData.instance.get(STORE);
        if (zones == null || !(zones.rawget(zone.getId()) instanceof KahluaTable policy)
                || !Boolean.TRUE.equals(policy.rawget("enabled"))
                || !(policy.rawget("births") instanceof KahluaTable births)
                || !(policy.rawget("x") instanceof Double x)
                || !(policy.rawget("y") instanceof Double y)
                || !(policy.rawget("z") instanceof Double z)
                || DesignationZoneAnimal.getZone(x.intValue(), y.intValue(), z.intValue()) != zone) return false;

        String product = animalType + ":" + breed;
        Object count = births.rawget(product);
        births.rawset(product, count instanceof Double number ? number + 1.0 : 1.0);
        return true;
    }

    private static final class EggClock {
        static final VarHandle LAST_HOUR = findHour();

        private static VarHandle findHour() {
            try {
                return MethodHandles.privateLookupIn(Food.class, MethodHandles.lookup())
                    .findVarHandle(Food.class, "lastEggTimeCheck", long.class);
            } catch (ReflectiveOperationException exception) {
                throw new IllegalStateException("CJS Animal Collectors: incompatible native egg clock", exception);
            }
        }
    }
}
