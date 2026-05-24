export interface UserProfile {
  id: string;
  email: string | null;
  displayName: string | null;
  avatarUrl: string | null;
  isGuest: boolean;
  onboardingComplete: boolean;
  favoriteGenreIds: number[];
}

export type AuthProvider = "email" | "apple" | "google" | "guest";
