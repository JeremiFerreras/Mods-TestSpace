package mods.testspace;

import com.mojang.logging.LogUtils;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.screens.ConnectScreen;
import net.minecraft.client.multiplayer.ServerData;
import net.minecraft.client.multiplayer.resolver.ServerAddress;
import net.neoforged.fml.common.Mod;
import net.neoforged.neoforge.client.event.ClientPlayerNetworkEvent;
import net.neoforged.neoforge.client.event.ClientTickEvent;
import net.neoforged.neoforge.common.NeoForge;
import org.slf4j.Logger;

@Mod("testspace")
public final class ClientSmokeMod {
    private static final Logger LOGGER = LogUtils.getLogger();
    private static boolean connectionRequested;
    private static boolean tickObserved;
    private static boolean worldReadyObserved;

    public ClientSmokeMod() {
        NeoForge.EVENT_BUS.addListener(ClientSmokeMod::onClientTick);
        NeoForge.EVENT_BUS.addListener(ClientSmokeMod::onClientPlayerLoggingIn);
        LOGGER.info("[testspace] client smoke listener registered");
    }

    public static void onClientPlayerLoggingIn(ClientPlayerNetworkEvent.LoggingIn event) {
        if (!worldReadyObserved) {
            worldReadyObserved = true;
            LOGGER.info("[testspace] client player logged in; graphical smoke actions may begin");
        }
    }

    public static void onClientTick(ClientTickEvent.Post event) {
        Minecraft client = Minecraft.getInstance();
        if (!tickObserved) {
            tickObserved = true;
            LOGGER.info("[testspace] client tick active; initial screen={}", client.screen);
        }
        if (client.level != null) {
            FunctionalClientProbes.tick(client);
            if (!worldReadyObserved) {
                worldReadyObserved = true;
                LOGGER.info("[testspace] client world ready; graphical smoke actions may begin");
            }
            return;
        }
        if (connectionRequested || client.screen == null || client.screen instanceof ConnectScreen) {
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
