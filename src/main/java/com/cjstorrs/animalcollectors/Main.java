package com.cjstorrs.animalcollectors;

import me.zed_0xff.zombie_buddy.Exposer;
import zombie.characters.animals.IsoAnimal;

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

        public static boolean available() {
            return true;
        }
    }
}
