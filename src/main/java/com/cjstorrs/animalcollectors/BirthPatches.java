package com.cjstorrs.animalcollectors;

import me.zed_0xff.zombie_buddy.Patch;
import zombie.characters.animals.IsoAnimal;
import zombie.inventory.types.Food;
import zombie.iso.objects.IsoHutch;

public final class BirthPatches {
    private BirthPatches() {}

    @Patch(className = "zombie.characters.animals.IsoAnimal", methodName = "addBaby", strictMatch = true)
    public static final class Mammal {
        @Patch.OnEnter(skipOn = true)
        public static boolean enter(@Patch.This IsoAnimal mother) {
            return BirthDiversion.divertBirth(mother);
        }
    }

    @Patch(className = "zombie.inventory.types.Food", methodName = "checkEggHatch", strictMatch = true)
    public static final class Egg {
        @Patch.OnEnter(skipOn = true)
        public static boolean enter(@Patch.This Food egg, @Patch.Argument(0) IsoHutch hutch,
                @Patch.Local("cjsDivertedHatch") boolean diverted) {
            diverted = egg.isFertilized() && BirthDiversion.shouldDivertEgg(egg, hutch);
            return diverted;
        }

        @Patch.OnExit
        public static void exit(@Patch.Local("cjsDivertedHatch") boolean diverted,
                @Patch.Return(readOnly = false) boolean hatchResult) {
            if (diverted) hatchResult = true;
        }
    }
}
