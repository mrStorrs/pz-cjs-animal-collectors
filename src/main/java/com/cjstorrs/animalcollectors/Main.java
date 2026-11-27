package com.cjstorrs.animalcollectors;

import me.zed_0xff.zombie_buddy.Exposer;
import se.krka.kahlua.vm.KahluaTable;
import zombie.characters.animals.IsoAnimal;
import zombie.inventory.InventoryItem;
import zombie.iso.IsoCell;

public final class Main {
    private Main() {}

    public static void main(String[] args) {
        Exposer.exposeClass(LuaApi.class);
    }

    @Exposer.LuaClass(name = "CjsAnimalCollectorsBridge")
    public static final class LuaApi {
        private LuaApi() {}

        public static void collectMilk(IsoAnimal animal) {
            Milking.collect(animal);
        }

        public static boolean migrateBirths(KahluaTable policy, String animalType, String breed, double count) {
            return BirthDiversion.queueGrowth(policy, animalType, breed, count);
        }

        public static InventoryItem adultCarcass(IsoCell cell, int x, int y, int z, String animalType, String breed) {
            return BirthDiversion.adultCarcass(cell, x, y, z, animalType, breed);
        }

        public static boolean available() {
            return true;
        }
    }
}
