package com.cjstorrs.animalcollectors;

import me.zed_0xff.zombie_buddy.Patch;
import se.krka.kahlua.vm.KahluaTable;
import zombie.characters.animals.IsoAnimal;
import zombie.characters.animals.datas.AnimalData;
import zombie.core.random.Rand;
import zombie.iso.areas.DesignationZoneAnimal;
import zombie.network.GameClient;
import zombie.network.GameServer;
import zombie.world.moddata.GlobalModData;

public final class Manure {
    static final String STORE = "CjsAnimalCollectorsManure";

    private Manure() {}

    public static boolean collect(IsoAnimal animal) {
        if (GameClient.client || GameServer.server || animal.isDead() || animal.isWild()
                || animal.getHutch() != null || animal.getVehicle() != null || animal.isOnHook()) return false;
        var zone = animal.getDZone();
        if (zone == null) return false;
        var zones = GlobalModData.instance.get(STORE);
        if (zones == null || !(zones.rawget(zone.getId()) instanceof KahluaTable collector)
                || !(collector.rawget("drops") instanceof KahluaTable drops)
                || !(collector.rawget("x") instanceof Double x)
                || !(collector.rawget("y") instanceof Double y)
                || !(collector.rawget("z") instanceof Double z)
                || !within(zone, x.intValue(), y.intValue(), z.intValue())
                || !within(zone, animal.getXi(), animal.getYi(), animal.getZi())) return false;

        String dung = animal.adef.dung;
        if (dung == null || dung.isEmpty()) return false;
        String item = dung.indexOf('.') < 0 ? "Base." + dung : dung;
        Object saved = drops.rawget(item);
        double pending = 0;
        if (saved != null) {
            if (!(saved instanceof Double count) || !Double.isFinite(count) || count < 0) return false;
            pending = count;
        }

        // Use the vanilla daily rolls without its ground-litter cap or random placement.
        if (Rand.Next(100) <= 60 && Rand.Next(100) <= animal.adef.dungChancePerDay) {
            drops.rawset(item, pending + 1);
        }
        return true;
    }

    private static boolean within(DesignationZoneAnimal zone, int x, int y, int z) {
        return z == zone.z && x >= zone.x && x < zone.x + zone.w && y >= zone.y && y < zone.y + zone.h;
    }

    @Patch(className = "zombie.characters.animals.datas.AnimalData", methodName = "checkPoop", strictMatch = true)
    public static final class DailyDrop {
        @Patch.OnEnter(skipOn = true)
        public static boolean enter(@Patch.This AnimalData data, @Patch.Argument(1) boolean forced) {
            return !forced && Manure.collect(data.parent);
        }
    }
}
