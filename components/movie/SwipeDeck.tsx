import { useCallback, useEffect } from "react";
import { Dimensions, StyleSheet, View } from "react-native";
import { Gesture, GestureDetector } from "react-native-gesture-handler";
import Animated, {
  runOnJS,
  useAnimatedStyle,
  useSharedValue,
  withSpring,
  withTiming,
} from "react-native-reanimated";
import type { Movie, SwipeAction } from "@/types/movie";
import {
  SWIPE_THRESHOLD,
  SWIPE_VELOCITY_THRESHOLD,
} from "@/constants/theme";
import { hapticOnSwipe } from "@/utils/haptics";
import { MovieCard } from "./MovieCard";

const { width: SCREEN_WIDTH } = Dimensions.get("window");
const OFF_SCREEN = SCREEN_WIDTH * 1.5;

interface SwipeDeckProps {
  movies: Movie[];
  onSwipe: (movie: Movie, action: SwipeAction) => void;
  onCardPress: (movie: Movie) => void;
  onRegisterTrigger?: (trigger: (action: SwipeAction) => void) => void;
}

export function SwipeDeck({
  movies,
  onSwipe,
  onCardPress,
  onRegisterTrigger,
}: SwipeDeckProps) {
  const translateX = useSharedValue(0);
  const translateY = useSharedValue(0);

  const topMovie = movies[0];
  const visibleStack = movies.slice(0, 3);

  const resetPosition = useCallback(() => {
    translateX.value = withSpring(0, { damping: 15, stiffness: 150 });
    translateY.value = withSpring(0, { damping: 15, stiffness: 150 });
  }, [translateX, translateY]);

  const flyAway = useCallback(
    (direction: "left" | "right", action: SwipeAction) => {
      if (!topMovie) return;
      const toX = direction === "right" ? OFF_SCREEN : -OFF_SCREEN;
      translateX.value = withTiming(toX, { duration: 280 }, () => {
        runOnJS(hapticOnSwipe)(action);
        runOnJS(onSwipe)(topMovie, action);
        translateX.value = 0;
        translateY.value = 0;
      });
    },
    [topMovie, onSwipe, translateX, translateY]
  );

  const triggerSwipe = useCallback(
    (action: SwipeAction) => {
      if (!topMovie) return;
      if (action === "dislike") flyAway("left", action);
      else if (action === "interested") flyAway("right", action);
      else {
        void hapticOnSwipe(action);
        onSwipe(topMovie, action);
        translateX.value = 0;
        translateY.value = 0;
      }
    },
    [topMovie, flyAway, onSwipe, translateX, translateY]
  );

  useEffect(() => {
    onRegisterTrigger?.(triggerSwipe);
  }, [onRegisterTrigger, triggerSwipe]);

  const pan = Gesture.Pan()
    .onUpdate((e) => {
      translateX.value = e.translationX;
      translateY.value = e.translationY * 0.3;
    })
    .onEnd((e) => {
      const shouldSwipeRight =
        e.translationX > SWIPE_THRESHOLD ||
        e.velocityX > SWIPE_VELOCITY_THRESHOLD;
      const shouldSwipeLeft =
        e.translationX < -SWIPE_THRESHOLD ||
        e.velocityX < -SWIPE_VELOCITY_THRESHOLD;

      if (shouldSwipeRight) {
        runOnJS(flyAway)("right", "interested");
      } else if (shouldSwipeLeft) {
        runOnJS(flyAway)("left", "dislike");
      } else {
        runOnJS(resetPosition)();
      }
    });

  const deckStyle = useAnimatedStyle(() => ({
    transform: [{ translateY: translateY.value * 0.1 }],
  }));

  if (!topMovie) return null;

  return (
    <View style={styles.container}>
      <GestureDetector gesture={pan}>
        <Animated.View style={[styles.deck, deckStyle]}>
          {visibleStack
            .slice()
            .reverse()
            .map((movie, reverseIndex) => {
              const index = visibleStack.length - 1 - reverseIndex;
              const isTop = index === 0;
              return (
                <MovieCard
                  key={movie.id}
                  movie={movie}
                  index={index}
                  translateX={isTop ? translateX : undefined}
                  isTop={isTop}
                  onPress={() => onCardPress(movie)}
                />
              );
            })}
        </Animated.View>
      </GestureDetector>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    alignItems: "center",
    justifyContent: "center",
  },
  deck: {
    width: SCREEN_WIDTH - 32,
    height: "92%",
    maxHeight: 620,
  },
});
