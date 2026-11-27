package com.cjstorrs.animalcollectors;

import java.lang.invoke.MethodHandles;
import java.lang.invoke.VarHandle;

import se.krka.kahlua.vm.KahluaTable;
import zombie.GameTime;
import zombie.Lua.LuaManager;
import zombie.characters.IsoPlayer;
import zombie.characters.animals.AnimalDefinitions;
import zombie.characters.animals.IsoAnimal;
import zombie.inventory.InventoryItem;
import zombie.inventory.types.Food;
import zombie.iso.IsoCell;
import zombie.iso.objects.IsoDeadBody;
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
                || !(policy.rawget("x") instanceof Double x)
                || !(policy.rawget("y") instanceof Double y)
                || !(policy.rawget("z") instanceof Double z)
                || DesignationZoneAnimal.getZone(x.intValue(), y.intValue(), z.intValue()) != zone) return false;

        return queueGrowth(policy, animalType, breed, 1.0);
    }

    static boolean queueGrowth(KahluaTable policy, String animalType, String breed, double count) {
        var newborn = AnimalDefinitions.getDef(animalType);
        var juvenileStage = newborn == null ? null : newborn.getGrowStage();
        if (juvenileStage == null || juvenileStage.nextStage == null) return false;
        String adultType = juvenileStage.nextStage;
        var adult = AnimalDefinitions.getDef(adultType);
        var adultStage = adult == null ? null : adult.getGrowStage();
        if (adultStage == null || adultStage.nextStage != null || adult.getBreedByName(breed) == null) return false;

        // Round up to an hour so births can share saved batches without maturing early.
        double readyHour = Math.ceil(GameTime.getInstance().getWorldAgeHours())
            + 24.0 * (juvenileStage.ageToGrow + adultStage.ageToGrow);
        var growing = getOrCreateTable(policy, "growing");
        var batch = getOrCreateTable(growing, readyHour);
        // Keep one credit pool per newborn type and breed, including old save credit.
        String product = animalType + ":" + breed;
        Object previous = batch.rawget(product);
        batch.rawset(product, (previous instanceof Double number ? number : 0.0) + count);
        return true;
    }

    private static KahluaTable getOrCreateTable(KahluaTable parent, Object key) {
        if (parent.rawget(key) instanceof KahluaTable table) return table;
        var table = LuaManager.platform.newTable();
        parent.rawset(key, table);
        return table;
    }

    static InventoryItem adultCarcass(IsoCell cell, int x, int y, int z, String animalType, String breed) {
        var definition = AnimalDefinitions.getDef(animalType);
        var stage = definition == null ? null : definition.getGrowStage();
        if (stage == null) return null;
        if (stage.nextStage != null) {
            animalType = stage.nextStage;
            definition = AnimalDefinitions.getDef(animalType);
            stage = definition == null ? null : definition.getGrowStage();
        }
        if (stage == null || stage.nextStage != null || definition.getBreedByName(breed) == null) return null;

        var adult = new IsoAnimal(cell, x, y, z, animalType, breed, false);
        var data = adult.getData();
        if (data == null) return null;
        adult.setAgeDebug(definition.minAge + stage.getAgeToGrow(adult));
        data.setSize(data.getMaxSize());
        data.setWeight(data.getMaxWeight());
        adult.setHealth(0);
        return new IsoDeadBody(adult, true, false).getItem();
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
