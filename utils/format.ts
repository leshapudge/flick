export function formatYear(releaseDate: string): string {
  if (!releaseDate) return "—";
  return releaseDate.split("-")[0] ?? "—";
}

export function formatRating(rating: number): string {
  return rating.toFixed(1);
}

export function formatRuntime(minutes: number | null | undefined): string {
  if (!minutes) return "—";
  const h = Math.floor(minutes / 60);
  const m = minutes % 60;
  if (h === 0) return `${m}m`;
  return `${h}h ${m}m`;
}

export function truncateText(text: string, maxLength: number): string {
  if (text.length <= maxLength) return text;
  return `${text.slice(0, maxLength).trim()}…`;
}

export function formatGenreNames(genres: { name: string }[], max = 3): string {
  return genres
    .slice(0, max)
    .map((g) => g.name)
    .join(" · ");
}
