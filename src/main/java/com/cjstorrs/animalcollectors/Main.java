package com.cjstorrs.animalcollectors;

import me.zed_0xff.zombie_buddy.Exposer;

public final class Main {
    private Main() {}

    public static void main(String[] args) {
        Exposer.exposeClass(LuaApi.class);
    }

    @Exposer.LuaClass(name = "CjsAnimalCollectorsBridge")
    public static final class LuaApi {
        private LuaApi() {}

        public static boolean available() {
            return true;
        }
    }
}
