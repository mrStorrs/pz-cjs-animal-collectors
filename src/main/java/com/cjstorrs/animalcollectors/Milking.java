package com.cjstorrs.animalcollectors;

import java.util.ArrayList;
import me.zed_0xff.zombie_buddy.Patch;
import se.krka.kahlua.vm.KahluaTable;
import zombie.characters.animals.IsoAnimal;
import zombie.characters.animals.datas.AnimalData;
import zombie.iso.areas.DesignationZoneAnimal;
import zombie.network.GameClient;
import zombie.network.GameServer;
import zombie.world.moddata.GlobalModData;

public final class Milking {
    private static final String STORE = "CjsAnimalCollectorsMilk";
    private static final double MAX_RAW_LITRES = 80.0;

    private Milking() {}

    public static void collect(IsoAnimal animal) {
        if (GameClient.client || GameServer.server || !animal.canBeMilked() || animal.isDead()
                || animal.isWild() || animal.getVehicle() != null || animal.isOnHook()) return;
        AnimalData data = animal.getData();
        float quantity = data.getMilkQuantity();
        if (!(quantity > 0.0F)) return;
        var zone = animal.getDZone();
        if (zone == null) return;
        var zones = GlobalModData.instance.get(STORE);
        if (zones == null || !(zones.rawget(zone.getId()) instanceof KahluaTable collector)
                || !(collector.rawget("milk") instanceof KahluaTable milk)
                || !(collector.rawget("x") instanceof Double x)
                || !(collector.rawget("y") instanceof Double y)
                || !(collector.rawget("z") instanceof Double z)
                || !inside(zone, x.intValue(), y.intValue(), z.intValue())
                || !inside(zone, animal.getXi(), animal.getYi(), animal.getZi())
                || hasNursingYoung(animal)
                || !(collector.rawget("total") instanceof Double total)
                || !Double.isFinite(total) || total < 0.0) return;
        String type = animal.getBreed().getMilkType();
        if (type == null || type.isEmpty()) return;

        Object saved = milk.rawget(type);
        double pending = 0.0;
        if (saved != null) {
            if (!(saved instanceof Double litres) || !Double.isFinite(litres) || litres < 0.0) return;
            pending = litres;
        }
        double available = Math.min(MAX_RAW_LITRES - total, quantity);
        if (available > 0.0) {
            milk.rawset(type, pending + available);
            collector.rawset("total", total + available);
        }
        data.setMilkQuantity(0.0F);
        data.updateLastTimeMilked();
    }

    private static boolean inside(DesignationZoneAnimal zone, int x, int y, int z) {
        return z == zone.z && x >= zone.x && x < zone.x + zone.w && y >= zone.y && y < zone.y + zone.h;
    }

    private static boolean hasNursingYoung(IsoAnimal animal) {
        var babies = animal.getBabies();
        if (babies == null) return false;
        for (int i = 0; i < babies.size(); i++) {
            var baby = babies.get(i);
            if (baby.isBaby() && baby.adef.eatFromMother && baby.getMother() == animal && !baby.isDead()) return true;
        }
        return false;
    }

    @Patch(className = "zombie.iso.areas.DesignationZoneAnimal", methodName = "removeZone", strictMatch = true)
    public static final class ZoneRemoval {
        @Patch.OnExit
        public static void exit(@Patch.Argument(0) DesignationZoneAnimal zone, @Patch.Argument(1) boolean sync) {
            if (GameClient.client || GameServer.server) return;
            pruneRemovedZones(STORE);
            pruneRemovedZones(Manure.STORE);
        }

        public static void pruneRemovedZones(String store) {
            var zones = GlobalModData.instance.get(store);
            if (zones == null) return;
            // Vanilla removes connected pens together, and animals can briefly retain their old zone.
            var records = zones.iterator();
            var removed = new ArrayList<Double>();
            while (records.advance()) {
                if (records.getKey() instanceof Double id && DesignationZoneAnimal.getZoneById(id) == null) {
                    removed.add(id);
                }
            }
            for (Double id : removed) zones.rawset(id, null);
        }
    }

    @Patch(className = "zombie.characters.animals.datas.AnimalData", methodName = "updateMilk", strictMatch = true)
    public static final class HourlyMilk {
        @Patch.OnExit
        public static void exit(@Patch.This AnimalData data) {
            Milking.collect(data.parent);
        }
    }
}
