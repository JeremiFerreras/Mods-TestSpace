package mods.testspace;

import com.mojang.logging.LogUtils;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Comparator;
import java.util.Locale;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.components.AbstractButton;
import net.minecraft.client.gui.screens.DeathScreen;
import net.minecraft.client.gui.screens.PauseScreen;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Direction;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.phys.BlockHitResult;
import net.minecraft.world.phys.Vec3;
import org.slf4j.Logger;

/** Executes test inputs on the render thread of the dedicated smoke client. */
final class FunctionalClientProbes {
    private static final Logger LOGGER = LogUtils.getLogger();
    private static final Path REQUEST = Path.of("functional-request.txt");
    private static String[] request;
    private static int age;
    private static boolean inputSent;
    private static int targetEntityId;
    private static int targetEntityTicks;

    private FunctionalClientProbes() {}

    static void tick(Minecraft client) {
        if (client.player == null || client.level == null || client.gameMode == null) {
            return;
        }
        try {
            if (Files.exists(REQUEST)) {
                request = Files.readString(REQUEST).strip().split("\\s+");
                Files.delete(REQUEST);
                LOGGER.info("[testspace] functional {} running {}", request[0], request[1]);
                age = 0;
                inputSent = false;
                targetEntityId = -1;
                targetEntityTicks = 0;
            }
            if (request != null) {
                age++;
                if (age > 300) {
                    client.options.keyAttack.setDown(false);
                    finish(false, "timed out waiting for " + request[1] + ", screen=" + client.screen
                        + ", player=" + client.player.position() + ", hit=" + client.hitResult
                        + ", hand=" + client.player.getMainHandItem());
                    return;
                }
                run(client);
            }
        } catch (IOException | RuntimeException error) {
            if (request != null) {
                client.options.keyAttack.setDown(false);
                finish(false, error.toString());
            }
            LOGGER.error("[testspace] functional client input failed", error);
        }
    }

    private static void run(Minecraft client) {
        if (client.screen instanceof PauseScreen) {
            client.setScreen(null);
        }
        switch (request[1]) {
            case "close" -> {
                client.player.closeContainer();
                client.setScreen(null);
                finish(true, "screen closed");
            }
            case "chest" -> {
                if (screenContains(client, "ironchest")) {
                    finish(true, client.screen.getClass().getName());
                } else if (retryInput()) {
                    BlockPos target = position();
                    if (BuiltInRegistries.BLOCK.getKey(client.level.getBlockState(target).getBlock())
                        .toString().equals("ironchest:iron_chest")) {
                        Vec3 face = new Vec3(target.getX() + 0.0625, target.getY() + 0.5, target.getZ() + 0.5);
                        client.gameMode.useItemOn(client.player, InteractionHand.MAIN_HAND,
                            new BlockHitResult(face, Direction.WEST, target, false));
                    }
                }
            }
            case "chop" -> {
                BlockPos target = position();
                if (client.level.getBlockState(target.above(3)).isAir() && inputSent) {
                    client.options.keyAttack.setDown(false);
                    client.gameMode.stopDestroyBlock();
                    finish(true, "upper tree block disappeared");
                } else if (BuiltInRegistries.ITEM.getKey(client.player.getMainHandItem().getItem())
                        .toString().equals("minecraft:diamond_axe")) {
                    Vec3 eye = client.player.getEyePosition();
                    Vec3 aim = Vec3.atCenterOf(target).subtract(eye);
                    client.player.lookAt(net.minecraft.commands.arguments.EntityAnchorArgument.Anchor.EYES,
                        eye.add(aim));
                    if (!client.gameMode.isDestroying() && retryInput()) {
                        client.gameMode.startDestroyBlock(target, Direction.WEST);
                        inputSent = true;
                    }
                    client.options.keyAttack.setDown(true);
                } else {
                    client.options.keyAttack.setDown(false);
                }
            }
            case "respawned" -> {
                if (client.player.isAlive() && !(client.screen instanceof DeathScreen)) {
                    finish(true, "player alive after death");
                }
            }
            case "equip" -> {
                var key = BuiltInRegistries.ITEM.getKey(client.player.getMainHandItem().getItem());
                if (key.toString().equals("artifacts:power_glove")) {
                    client.gameMode.useItem(client.player, InteractionHand.MAIN_HAND);
                    finish(true, "sent use-item input");
                }
            }
            case "corpse" -> {
                if (screenContains(client, "corpse")) {
                    finish(true, client.screen.getClass().getName());
                } else if (!inputSent) {
                    client.level.getEntities(client.player, client.player.getBoundingBox().inflate(4),
                        entity -> BuiltInRegistries.ENTITY_TYPE.getKey(entity.getType()).toString().equals("corpse:corpse"))
                        .stream().min(Comparator.comparingDouble(entity -> entity.distanceToSqr(client.player)))
                        .ifPresent(entity -> {
                            if (entity.getId() != targetEntityId) {
                                targetEntityId = entity.getId();
                                targetEntityTicks = 0;
                            }
                            if (++targetEntityTicks >= 12) {
                                client.gameMode.interact(client.player, entity, InteractionHand.MAIN_HAND);
                                inputSent = true;
                            }
                        });
                }
            }
            case "transfer" -> {
                if (screenContains(client, "corpse")) {
                    for (var child : client.screen.children()) {
                        if (child instanceof AbstractButton button && button.active
                            && button.getMessage().getString().toLowerCase(Locale.ROOT).contains("transfer")) {
                            button.onPress();
                            finish(true, "pressed corpse transfer button");
                            break;
                        }
                    }
                }
            }
            default -> finish(false, "unknown action " + request[1]);
        }
    }

    private static BlockPos position() {
        return new BlockPos(Integer.parseInt(request[2]), Integer.parseInt(request[3]),
            Integer.parseInt(request[4]));
    }

    private static boolean retryInput() {
        return age % 12 == 1;
    }

    private static boolean screenContains(Minecraft client, String namespace) {
        return client.screen != null
            && client.screen.getClass().getName().toLowerCase(Locale.ROOT).contains(namespace);
    }

    private static void finish(boolean success, String detail) {
        LOGGER.info("[testspace] functional {} {} {}", request[0], success ? "OK" : "FAIL", detail);
        request = null;
    }
}
