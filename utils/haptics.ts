import * as Haptics from "expo-haptics";
import type { SwipeAction } from "@/types/movie";

export async function hapticOnSwipe(action: SwipeAction): Promise<void> {
  switch (action) {
    case "dislike":
      await Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
      break;
    case "interested":
      await Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success);
      break;
    case "watched":
      await Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium);
      break;
    case "favorite":
      await Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success);
      break;
  }
}

export async function hapticLight(): Promise<void> {
  await Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
}

export async function hapticSelection(): Promise<void> {
  await Haptics.selectionAsync();
}
