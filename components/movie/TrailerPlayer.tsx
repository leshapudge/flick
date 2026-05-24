import { StyleSheet, View } from "react-native";
import { WebView } from "react-native-webview";
import type { TMDBVideo } from "@/types/movie";
import { COLORS } from "@/constants/theme";

interface TrailerPlayerProps {
  video: TMDBVideo | undefined;
  height?: number;
}

export function TrailerPlayer({ video, height = 220 }: TrailerPlayerProps) {
  if (!video) return null;

  const embedHtml = `
    <!DOCTYPE html>
    <html>
      <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
          * { margin: 0; padding: 0; }
          body { background: #0A0A0F; }
          .video-container {
            position: relative;
            width: 100%;
            padding-bottom: 56.25%;
            height: 0;
          }
          iframe {
            position: absolute;
            top: 0; left: 0;
            width: 100%; height: 100%;
            border: 0;
          }
        </style>
      </head>
      <body>
        <div class="video-container">
          <iframe
            src="https://www.youtube.com/embed/${video.key}?playsinline=1&rel=0&modestbranding=1"
            allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture"
            allowfullscreen
          ></iframe>
        </div>
      </body>
    </html>
  `;

  return (
    <View style={[styles.container, { height }]}>
      <WebView
        source={{ html: embedHtml }}
        style={styles.webview}
        allowsFullscreenVideo
        mediaPlaybackRequiresUserAction={false}
        scrollEnabled={false}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    borderRadius: 16,
    overflow: "hidden",
    backgroundColor: COLORS.surface,
  },
  webview: {
    flex: 1,
    backgroundColor: "transparent",
  },
});
