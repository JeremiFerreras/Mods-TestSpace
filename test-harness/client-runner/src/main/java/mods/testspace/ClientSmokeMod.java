package mods.testspace;

import com.mojang.logging.LogUtils;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.screens.ConnectScreen;
import net.minecraft.client.gui.screens.TitleScreen;
import net.minecraft.client.multiplayer.ServerData;
import net.minecraft.client.multiplayer.resolver.ServerAddress;
import net.neoforged.fml.common.Mod;
import net.neoforged.neoforge.client.event.ClientTickEvent;
import net.neoforged.neoforge.common.NeoForge;
import org.slf4j.Logger;

@Mod("testspace")
public final class ClientSmokeMod {
    private static final Logger LOGGER = LogUtils.getLogger();
    private static boolean connectionRequested;
    private static boolean tickObserved;

    public ClientSmokeMod() {
        NeoForge.EVENT_BUS.addListener(ClientSmokeMod::onClientTick);
        LOGGER.info("[testspace] client smoke listener registered");
    }

    public static void onClientTick(ClientTickEvent.Post event) {
        Minecraft client = Minecraft.getInstance();
        if (!tickObserved) {
            tickObserved = true;
            LOGGER.info("[testspace] client tick active; initial screen={}", client.screen);
        }
        if (connectionRequested || client.level != null || !(client.screen instanceof TitleScreen)) {
            return;
        }

        connectionRequested = true;
        LOGGER.info("[testspace] connecting to dedicated smoke server");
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
