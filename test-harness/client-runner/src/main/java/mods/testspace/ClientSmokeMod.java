package mods.testspace;

import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.screens.ConnectScreen;
import net.minecraft.client.gui.screens.TitleScreen;
import net.minecraft.client.multiplayer.ServerData;
import net.minecraft.client.multiplayer.resolver.ServerAddress;
import net.neoforged.api.distmarker.Dist;
import net.neoforged.bus.api.SubscribeEvent;
import net.neoforged.fml.common.EventBusSubscriber;
import net.neoforged.fml.common.Mod;
import net.neoforged.neoforge.client.event.ClientTickEvent;

@Mod("testspace")
@EventBusSubscriber(modid = "testspace", value = Dist.CLIENT)
public final class ClientSmokeMod {
    private static boolean connectionRequested;

    public ClientSmokeMod() {
    }

    @SubscribeEvent
    public static void onClientTick(ClientTickEvent.Post event) {
        Minecraft client = Minecraft.getInstance();
        if (connectionRequested || client.level != null || !(client.screen instanceof TitleScreen)) {
            return;
        }

        connectionRequested = true;
        ConnectScreen.startConnecting(
            client.screen,
            client,
            ServerAddress.parseString("127.0.0.1:25565"),
            new ServerData("Mods-TestSpace CI", "127.0.0.1:25565", ServerData.Type.OTHER),
            true,
            null
        );
    }
}
